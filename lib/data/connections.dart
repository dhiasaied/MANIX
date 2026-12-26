/// Places finished work can be sent. Each one opens that service's own
/// public compose page or app, so MANIX never needs a password or a key.
enum Connection {
  email('Email', 'Your mail app', 0xFF3F5D7D),
  gmail('Gmail', 'New message in Gmail', 0xFFB5402F),
  outlook('Outlook', 'New message in Outlook', 0xFF1D62A8),
  calendar('Google Calendar', 'New event with the text attached', 0xFF2C6FBB),
  whatsapp('WhatsApp', 'Pick a chat and send', 0xFF1F7A4C),
  telegram('Telegram', 'Pick a chat and send', 0xFF2A7FA8),
  sms('Messages', 'A text message on this phone', 0xFF5A7A32),
  x('X', 'A new post, shortened to fit', 0xFF2B2B2E),
  reddit('Reddit', 'A new text post', 0xFFB34A1E);

  const Connection(this.label, this.about, this.tint);
  final String label;
  final String about;
  final int tint;

  /// Compose links have a length limit, so long work is cut and marked.
  Uri compose(String title, String text) {
    final max = this == x ? 240 : 1500;
    final body = text.length <= max ? text : '${text.substring(0, max - 1)}…';
    Uri web(String host, String path, Map<String, String> q) => Uri.https(host, path, q);
    String enc(Map<String, String> q) =>
        q.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');
    return switch (this) {
      email => Uri.parse('mailto:?${enc({'subject': title, 'body': body})}'),
      sms => Uri.parse('sms:?${enc({'body': body})}'),
      gmail => web('mail.google.com', '/mail/', {'view': 'cm', 'fs': '1', 'su': title, 'body': body}),
      outlook => web('outlook.office.com', '/mail/deeplink/compose', {'subject': title, 'body': body}),
      calendar => web('calendar.google.com', '/calendar/render', {'action': 'TEMPLATE', 'text': title, 'details': body}),
      whatsapp => web('wa.me', '/', {'text': body}),
      telegram => web('t.me', '/share/url', {'url': title, 'text': body}),
      x => web('twitter.com', '/intent/tweet', {'text': body}),
      reddit => web('www.reddit.com', '/submit', {'title': title, 'text': body}),
    };
  }
}
