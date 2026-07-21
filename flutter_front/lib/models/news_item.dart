class NewsItem {
  final String id;
  final String title;
  final String category;
  final String imageUrl;
  final String summary;
  final DateTime publishedAt;

  NewsItem({
    required this.id,
    required this.title,
    required this.category,
    required this.imageUrl,
    required this.summary,
    required this.publishedAt,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    return NewsItem(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      imageUrl: json['imageUrl'] as String,
      summary: json['summary'] as String,
      publishedAt: DateTime.parse(json['publishedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'imageUrl': imageUrl,
      'summary': summary,
      'publishedAt': publishedAt.toIso8601String(),
    };
  }
}
