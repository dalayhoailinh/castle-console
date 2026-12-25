import 'dart:convert';

import 'package:equatable/equatable.dart';

class Pairing extends Equatable {
  static const _version = 1;
  static const keyBytes = 32;

  final List<int> key;
  final List<String> addresses;
  final String? publicUrl;

  const Pairing({required this.key, required this.addresses, this.publicUrl});

  String encode() => jsonEncode({
    'v': _version,
    'k': base64Url.encode(key),
    'a': addresses,
    'u': ?publicUrl,
  });

  static Pairing? decode(String text) {
    try {
      final json = jsonDecode(text.trim());
      if (json case {
        'v': _version,
        'k': final String key,
        'a': final List<Object?> addresses,
      }) {
        final bytes = base64Url.decode(key);
        final url = json['u'];
        if (bytes.length != keyBytes) return null;
        if (url is String && !url.startsWith('https://')) return null;
        return Pairing(
          key: bytes,
          addresses: addresses.whereType<String>().toList(),
          publicUrl: url is String ? url : null,
        );
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  List<Object?> get props => [key, addresses, publicUrl];

  @override
  String toString() => 'Pairing(<hidden>)';
}
