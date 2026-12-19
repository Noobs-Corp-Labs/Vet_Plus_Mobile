import '../repositories/herd_repository.dart';
import 'herd_file_codec.dart';
import 'herd_file_gateway.dart';
import 'incoming_herd_file.dart';

/// O que as telas de exportar, importar e desfazer precisam (spec 009).
class HerdServices {
  HerdServices({
    required this.repository,
    required this.files,
    this.codec = const HerdFileCodec(),
  }) : incoming = IncomingHerdFile(files);

  final HerdRepository repository;
  final HerdFileGateway files;
  final HerdFileCodec codec;
  final IncomingHerdFile incoming;
}
