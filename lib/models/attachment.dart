import 'dart:typed_data';

class Attachment {
  final String id;
  final String name;
  final String type;
  final int size;
  final int w;
  final int h;
  final String? localPath;
  final Uint8List? bytes;

  const Attachment({
    required this.id,
    required this.name,
    required this.type,
    required this.size,
    this.w = 0,
    this.h = 0,
    this.localPath,
    this.bytes,
  });

  bool get isImage {
    final lower = type.toLowerCase();
    return lower.startsWith('image/') &&
        !lower.contains('svg') &&
        (lower.contains('jpeg') ||
            lower.contains('jpg') ||
            lower.contains('png') ||
            lower.contains('webp') ||
            lower.contains('gif'));
  }

  String get extensionUpper {
    final dot = name.lastIndexOf('.');
    if (dot != -1 && dot < name.length - 1) {
      return name.substring(dot + 1).toUpperCase();
    }
    return 'FILE';
  }

  String get formattedSize {
    if (size >= 1048576) {
      return '${(size / 1048576).toStringAsFixed(1)} MB';
    } else if (size >= 1024) {
      return '${(size / 1024).round()} KB';
    } else {
      return '$size B';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'size': size,
        'w': w,
        'h': h,
      };

  factory Attachment.fromJson(Map<String, dynamic> json, {String? localPath, Uint8List? bytes}) {
    return Attachment(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'file').toString(),
      type: (json['type'] ?? 'application/octet-stream').toString(),
      size: (json['size'] as num?)?.toInt() ?? 0,
      w: (json['w'] as num?)?.toInt() ?? 0,
      h: (json['h'] as num?)?.toInt() ?? 0,
      localPath: localPath,
      bytes: bytes,
    );
  }

  Attachment copyWith({
    String? id,
    String? name,
    String? type,
    int? size,
    int? w,
    int? h,
    String? localPath,
    Uint8List? bytes,
  }) {
    return Attachment(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      size: size ?? this.size,
      w: w ?? this.w,
      h: h ?? this.h,
      localPath: localPath ?? this.localPath,
      bytes: bytes ?? this.bytes,
    );
  }
}
