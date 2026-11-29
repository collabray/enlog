class ExternalReference {
  final String name;
  final String rev;
  final String tool;
  final String link;

  const ExternalReference({
    this.name = '',
    this.rev = '',
    this.tool = '',
    this.link = '',
  });

  bool get isEmpty => name.trim().isEmpty && link.trim().isEmpty;
  bool get isNotEmpty => !isEmpty;

  String get formattedLine {
    final parts = <String>[];
    if (name.trim().isNotEmpty) parts.add(name.trim());
    if (rev.trim().isNotEmpty) parts.add(rev.trim());
    if (tool.trim().isNotEmpty) parts.add('(${tool.trim()})');
    if (link.trim().isNotEmpty) parts.add(link.trim());
    return parts.join(' ');
  }

  Map<String, dynamic> toJson() => {
        'name': name.length > 160 ? name.substring(0, 160) : name,
        'rev': rev.length > 60 ? rev.substring(0, 60) : rev,
        'tool': tool.length > 80 ? tool.substring(0, 80) : tool,
        'link': link.length > 500 ? link.substring(0, 500) : link,
      };

  factory ExternalReference.fromJson(Map<String, dynamic> json) {
    return ExternalReference(
      name: (json['name'] ?? '').toString(),
      rev: (json['rev'] ?? '').toString(),
      tool: (json['tool'] ?? '').toString(),
      link: (json['link'] ?? '').toString(),
    );
  }

  ExternalReference copyWith({
    String? name,
    String? rev,
    String? tool,
    String? link,
  }) {
    return ExternalReference(
      name: name ?? this.name,
      rev: rev ?? this.rev,
      tool: tool ?? this.tool,
      link: link ?? this.link,
    );
  }
}
