/// `1 animal`, `3 animais`.
String countText(int count, String singular, String plural) =>
    '$count ${count == 1 ? singular : plural}';
