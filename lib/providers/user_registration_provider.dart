import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/local_store_exception.dart';

class UserRegistrationProvider extends ChangeNotifier {
  UserRegistrationProvider(this._repository);

  final UserRepository _repository;

  bool isSubmitting = false;
  bool isSuccess = false;
  String? errorMessage;

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (isSubmitting) {
      return;
    }

    isSubmitting = true;
    isSuccess = false;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.register(
        UserRegistration(
          name: name.trim(),
          email: email.trim(),
          password: password,
        ),
      );
      isSuccess = true;
    } on LocalStoreException catch (error) {
      errorMessage = error.message;
    } on ApiClientException catch (error) {
      final duplicateEmail =
          error.statusCode == 400 &&
          error.message.toLowerCase().contains('email');
      errorMessage = duplicateEmail
          ? 'Este email já está cadastrado.'
          : error.message;
    } on SocketException {
      errorMessage =
          'Serviço indisponível. Verifique sua conexão e tente novamente.';
    } on HttpException catch (error) {
      errorMessage = error.message;
    } on FormatException {
      errorMessage = 'O servidor retornou uma resposta inválida.';
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }
}
