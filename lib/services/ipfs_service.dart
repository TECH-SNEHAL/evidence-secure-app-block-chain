import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../core/constants/config.dart';

class IpfsService {
  IpfsService._();
  static final IpfsService instance = IpfsService._();

  final Dio _dio = Dio();

  /// Upload a file to Pinata IPFS and return the CID.
  Future<String> uploadFile({
    required File file,
    required String fileName,
    Map<String, dynamic>? metadata,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: fileName,
      ),
      if (metadata != null)
        'pinataMetadata': MultipartFile.fromString(
          _buildMetadataJson(metadata),
          contentType: DioMediaType('application', 'json'),
        ),
    });

    final response = await _dio.post(
      AppConfig.pinataUrl,
      data: formData,
      options: Options(
        headers: {
          'Authorization': 'Bearer ${AppConfig.pinataJwt}',
        },
      ),
    );

    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      return data['IpfsHash'] as String;
    } else {
      throw Exception('IPFS upload failed: ${response.statusCode}');
    }
  }

  /// Download file bytes from IPFS gateway.
  Future<Uint8List> downloadFile(String cid) async {
    final url = '${AppConfig.ipfsGateway}/$cid';

    final response = await _dio.get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );

    if (response.statusCode == 200 && response.data != null) {
      return Uint8List.fromList(response.data!);
    }
    throw Exception('Failed to download from IPFS: $cid');
  }

  String _buildMetadataJson(Map<String, dynamic> meta) {
    final name = meta['name'] ?? 'evidence';
    final keyvalues = meta['keyvalues'] ?? {};
    return '{"name":"$name","keyvalues":${_jsonEncode(keyvalues)}}';
  }

  String _jsonEncode(Map<String, dynamic> map) {
    final pairs =
        map.entries.map((e) => '"${e.key}":"${e.value}"').join(',');
    return '{$pairs}';
  }
}