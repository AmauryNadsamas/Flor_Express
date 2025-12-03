import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

class GoogleSignInService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static bool isInitialize = false;

  static Future<void> initSignIn() async {
    if (!isInitialize) {
      await _googleSignIn.initialize(
        serverClientId: '256990726537-2gor6i58vkovelrjop186cn1kcvof1tm.apps.googleusercontent.com',
      );
    }
    isInitialize = true;
  }

  static Future<void> insertUserToSQL(User user) async {
    try {
      final url = Uri.parse("https://violet-bat-572358.hostingersite.com/flor_express/movil/google_signin.php");
      final response = await http.post(url, body: {
        'uid': user.uid,
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'photoURL': user.photoURL ?? '',
        'provider': 'google',
      });

      if (response.statusCode == 200) {
        print('Usuario insertado exitosamente en la base de datos');
      } else {
        print('Error al insertar usuario: ${response.statusCode}');
        print('Respuesta del servidor: ${response.body}');
        throw Exception('Error del servidor: ${response.statusCode}');
      }
    } catch (e) {
      print('Error en insertUserToSQL: $e');
      throw Exception('No se pudo conectar con el servidor: $e');
    }
  }

  static Future<UserCredential?> signInWithGoogle() async {
    try {
      await initSignIn();

      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final idToken = googleUser.authentication.idToken;
      final authorizationClient = googleUser.authorizationClient;

      GoogleSignInClientAuthorization? authorization = await authorizationClient
          .authorizationForScopes(['email', 'profile']);
      final accessToken = authorization?.accessToken;

      if (accessToken == null) {
        final authorization2 = await authorizationClient.authorizationForScopes(
          ['email', 'profile'],
        );
        if (authorization2?.accessToken == null) {
          throw FirebaseAuthException(
              code: "token_error",
              message: "No se pudo obtener el token de acceso de Google"
          );
        }
        authorization = authorization2;
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: idToken,
      );

      final UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        await insertUserToSQL(user);
        print('Usuario autenticado exitosamente: ${user.email}');
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      print('Error de autenticación Firebase: ${e.code} - ${e.message}');

      switch (e.code) {
        case 'network-request-failed':
          throw Exception('Error de conexión a internet. Verifica tu conexión e intenta nuevamente.');
        case 'invalid-credential':
          throw Exception('Credenciales inválidas. Por favor, intenta iniciar sesión nuevamente.');
        case 'account-exists-with-different-credential':
          throw Exception('Ya existe una cuenta con este correo electrónico usando otro método de inicio de sesión.');
        case 'user-disabled':
          throw Exception('Esta cuenta ha sido deshabilitada. Contacta al soporte técnico.');
        case 'user-not-found':
          throw Exception('No se encontró una cuenta con este correo electrónico.');
        case 'wrong-password':
          throw Exception('Contraseña incorrecta. Por favor, verifica tus credenciales.');
        case 'too-many-requests':
          throw Exception('Demasiados intentos fallidos. Por favor, espera unos minutos e intenta nuevamente.');
        case 'operation-not-allowed':
          throw Exception('El inicio de sesión con Google no está habilitado. Contacta al administrador.');
        default:
          throw Exception('Error de autenticación: ${e.message}');
      }
    } on GoogleSignInException catch (e) {
      print('Error de Google Sign-In: $e');

      // Manejo basado en el análisis del error completo
      final errorString = e.toString().toLowerCase();

      if (errorString.contains('canceled') || errorString.contains('cancelado')) {
        throw Exception('Inicio de sesión cancelado por el usuario.');
      } else if (errorString.contains('failed') || errorString.contains('falló') || errorString.contains('error')) {
        throw Exception('Error en el inicio de sesión de Google. Por favor, intenta nuevamente.');
      } else if (errorString.contains('denied') || errorString.contains('denegado')) {
        throw Exception('Permiso denegado para acceder a la cuenta de Google.');
      } else if (errorString.contains('network') || errorString.contains('red') || errorString.contains('internet')) {
        throw Exception('Error de conexión. Verifica tu internet e intenta nuevamente.');
      } else if (errorString.contains('sign_in') || errorString.contains('signin') || errorString.contains('authentication')) {
        throw Exception('No se pudo completar el inicio de sesión con Google.');
      } else if (errorString.contains('invalid') || errorString.contains('inválido')) {
        throw Exception('Credenciales inválidas. Por favor, intenta nuevamente.');
      } else {
        throw Exception('Error en el inicio de sesión con Google. Por favor, intenta nuevamente.');
      }
    } catch (e) {
      print('Error inesperado en signInWithGoogle: $e');

      if (e.toString().contains('SocketException') || e.toString().contains('Network is unreachable')) {
        throw Exception('Error de conexión. Verifica tu conexión a internet e intenta nuevamente.');
      } else if (e.toString().contains('TimeoutException')) {
        throw Exception('Tiempo de espera agotado. Por favor, intenta nuevamente.');
      } else if (e.toString().contains('PlatformException')) {
        throw Exception('Error del dispositivo. Por favor, reinicia la aplicación e intenta nuevamente.');
      } else {
        throw Exception('Error inesperado: $e');
      }
    }
  }

  static Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
      print('Sesión cerrada exitosamente');
    } on FirebaseAuthException catch (e) {
      print('Error al cerrar sesión en Firebase: ${e.code} - ${e.message}');
      throw Exception('Error al cerrar sesión: ${e.message}');
    } catch (e) {
      print('Error inesperado al cerrar sesión: $e');
      throw Exception('Error inesperado al cerrar sesión: $e');
    }
  }

  static User? getCurrentUser() {
    try {
      return _auth.currentUser;
    } catch (e) {
      print('Error al obtener usuario actual: $e');
      return null;
    }
  }

  static Future<bool> isUserSignedIn() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await user.reload();
        return _auth.currentUser != null;
      }
      return false;
    } catch (e) {
      print('Error verificando estado de sesión: $e');
      return false;
    }
  }

  static Future<void> reauthenticateUser() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await user.reload();
        print('Usuario reautenticado exitosamente');
      }
    } catch (e) {
      print('Error en reautenticación: $e');
      throw Exception('Error al verificar la sesión: $e');
    }
  }

  static Future<void> deleteUserAccount() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await user.delete();
        print('Cuenta de usuario eliminada exitosamente');
      }
    } on FirebaseAuthException catch (e) {
      print('Error al eliminar cuenta: ${e.code} - ${e.message}');

      switch (e.code) {
        case 'requires-recent-login':
          throw Exception('Para eliminar tu cuenta, debes iniciar sesión nuevamente por seguridad.');
        case 'user-not-found':
          throw Exception('No se encontró la cuenta para eliminar.');
        case 'network-request-failed':
          throw Exception('Error de conexión. No se pudo eliminar la cuenta.');
        default:
          throw Exception('Error al eliminar cuenta: ${e.message}');
      }
    } catch (e) {
      print('Error inesperado al eliminar cuenta: $e');
      throw Exception('Error inesperado al eliminar la cuenta: $e');
    }
  }

  static Future<String?> getUserToken() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final token = await user.getIdToken();
        return token;
      }
      return null;
    } catch (e) {
      print('Error obteniendo token de usuario: $e');
      return null;
    }
  }

  static Future<void> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
        print('Correo de verificación enviado');
      }
    } on FirebaseAuthException catch (e) {
      print('Error enviando verificación de email: ${e.code} - ${e.message}');
      throw Exception('Error al enviar correo de verificación: ${e.message}');
    } catch (e) {
      print('Error inesperado enviando verificación: $e');
      throw Exception('Error inesperado: $e');
    }
  }

  static Future<void> updateUserProfile({String? displayName, String? photoURL}) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await user.updateDisplayName(displayName);
        await user.updatePhotoURL(photoURL);
        print('Perfil de usuario actualizado exitosamente');
      }
    } on FirebaseAuthException catch (e) {
      print('Error actualizando perfil: ${e.code} - ${e.message}');
      throw Exception('Error al actualizar perfil: ${e.message}');
    } catch (e) {
      print('Error inesperado actualizando perfil: $e');
      throw Exception('Error inesperado: $e');
    }
  }
}