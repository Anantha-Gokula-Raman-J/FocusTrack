class TodoItem {
  const TodoItem({required this.text, required this.done, this.carriedFrom});
  final String text;
  final bool done;

  /// Day key (yyyy-MM-dd) the task was first planned on when it was carried
  /// into a later day; null for tasks added on the day they belong to.
  final String? carriedFrom;
  factory TodoItem.fromJson(Map<String, dynamic> json) => TodoItem(
    text: json['text'] as String,
    done: json['done'] as bool,
    carriedFrom: json['carriedFrom'] as String?,
  );
  Map<String, dynamic> toJson() => {
    'text': text,
    'done': done,
    if (carriedFrom != null) 'carriedFrom': carriedFrom,
  };
}
