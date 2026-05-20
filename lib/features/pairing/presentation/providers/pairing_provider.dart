import 'package:flutter/material.dart';
import '../../domain/usecases/generate_pair_code.dart';
import '../../domain/usecases/join_with_pair_code.dart';

enum PairingStatus { idle, loading, success, error }

class PairingProvider extends ChangeNotifier {
  final GeneratePairCode _generatePairCode;
  final JoinWithPairCode _joinWithPairCode;

  PairingProvider({
    required GeneratePairCode generatePairCode,
    required JoinWithPairCode joinWithPairCode,
  })  : _generatePairCode = generatePairCode,
        _joinWithPairCode = joinWithPairCode;

  PairingStatus _status = PairingStatus.idle;
  String? _pairCode;
  String? _errorMessage;

  PairingStatus get status => _status;
  String? get pairCode => _pairCode;
  String? get errorMessage => _errorMessage;

  Future<void> generateCode() async {
    _status = PairingStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _pairCode = await _generatePairCode.call();
      _status = PairingStatus.success;
    } catch (e) {
      _errorMessage = e.toString();
      _status = PairingStatus.error;
    }
    notifyListeners();
  }

  Future<bool> joinCode(String code) async {
    _status = PairingStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      await _joinWithPairCode.call(code.toUpperCase().trim());
      _status = PairingStatus.success;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = PairingStatus.error;
      notifyListeners();
      return false;
    }
  }

  void reset() {
    _status = PairingStatus.idle;
    _pairCode = null;
    _errorMessage = null;
    notifyListeners();
  }
}
