import 'package:google_sign_in/google_sign_in.dart';

/// Lets somebody choose one of the Google accounts on their phone. Gives back Google's word on who
/// they are, for our server to check, or null if they changed their mind. Tests replace it.
Future<String?> Function(String client) askGoogle = _ask;

bool _ready = false;
Future<String?> _ask(String client) async {
  try {
    if (!_ready) await GoogleSignIn.instance.initialize(serverClientId: client);
    _ready = true;
    final account = await GoogleSignIn.instance.authenticate();
    // So the next log in asks which account again.
    final token = account.authentication.idToken;
    GoogleSignIn.instance.signOut().ignore();
    return token;
  } on GoogleSignInException {
    return null;
  }
}
