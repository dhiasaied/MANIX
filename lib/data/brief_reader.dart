import '../domain/capability.dart';
import '../domain/work.dart';

String capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String clip(String s, int max) {
  if (s.length <= max) return s;
  final cut = s.substring(0, max);
  final space = cut.lastIndexOf(' ');
  return '${space > max * .6 ? cut.substring(0, space) : cut}…';
}

const _words = <Capability, List<String>>{
  Capability.game: ['game', 'playable', 'arcade', 'gameplay'],
  Capability.slides: ['slide', 'slides', 'deck', 'presentation', 'pitch', 'keynote', 'powerpoint'],
  Capability.website: ['website', 'web', 'site', 'landing', 'homepage', 'webpage', 'portfolio'],
  Capability.sheet: ['spreadsheet', 'sheet', 'table', 'budget', 'csv', 'excel', 'tracker', 'expenses'],
  Capability.design: ['poster', 'flyer', 'banner', 'design', 'cover', 'invitation', 'logo'],
  Capability.research: ['research', 'compare', 'investigate', 'market', 'competitors', 'sources', 'study'],
  Capability.docs: ['document', 'doc', 'report', 'letter', 'article', 'essay', 'guide', 'plan', 'proposal', 'memo'],
};

/// The capability whose word comes first in the prompt wins, since people
/// name the thing they want before what it is about.
Capability guessCapability(String prompt) {
  final words = prompt.toLowerCase().split(RegExp(r'[^a-zà-ÿ]+'));
  for (final w in words) {
    for (final e in _words.entries) {
      if (e.value.contains(w)) return e.key;
    }
  }
  return Capability.docs;
}

/// "Create a pitch deck about solar kiosks for investors" → "solar kiosks".
/// With [article] it keeps "a" or "the", so it can stand inside a sentence.
String topicOf(String prompt, {bool article = false}) {
  var t = prompt.trim().split(RegExp(r'[\n]|(?<=[a-z]{2})[.!?](?:\s|$)')).first.trim();
  t = t.replaceFirst(
      RegExp(
          r'^(?:please\s+|can you\s+|could you\s+|i want(?: you)? to\s+|i need\s+|help me\s+)*'
          r'(?:create|make|build|write|design|draft|prepare|generate|plan|research|compare|investigate|develop)?\s*'
          r'(?:me\s+)?',
          caseSensitive: false),
      '');
  // Drop the name of the format when it is followed by "about", "for", ...
  final link = RegExp(r'^(.{0,48}?)\b(?:about|on|for|of|that|which|explaining|called|named|to|:)\s+(.+)$', caseSensitive: false)
      .firstMatch(t);
  if (link != null) {
    final format = link.group(1)!.toLowerCase().split(RegExp(r'[^a-z]+'));
    if (format.any((w) => _words.values.any((l) => l.contains(w)))) t = link.group(2)!;
  } else {
    // "a poster" alone, or "a jazz night poster": keep what describes it.
    final kept = t.split(' ').where((w) => !_words.values.any((l) => l.contains(w.toLowerCase()))).join(' ');
    if (kept.replaceFirst(RegExp(r'^(a|an|the|my)\s*$', caseSensitive: false), '').isNotEmpty) t = kept;
  }
  // "for my class" says who it is for, not what it is about.
  t = t.replaceFirst(
      RegExp(r'\s+for (?:my |our |the )?(?:class|team|friends|family|kids|students|investors|boss|clients|customers)\b.*$', caseSensitive: false), '');
  // A list after a colon holds the points, not the topic.
  t = t.split(RegExp(r':\s')).first;
  if (!article) t = t.replaceFirst(RegExp(r'^(?:a|an|the)\s+', caseSensitive: false), '');
  t = t.replaceAll(RegExp(r'[\s.,:;!?]+$'), '');
  return t.isEmpty ? 'this idea' : clip(t, 70);
}

const _numbers = {'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10, 'twelve': 12};

/// "8 slides", "five sections" → how many parts were asked for.
int? partsAsked(String prompt) {
  final m = RegExp(r'\b(\d{1,2}|three|four|five|six|seven|eight|nine|ten|twelve)[\s-]+(?:slides?|sections?|pages?|parts?|chapters?|questions?)\b',
          caseSensitive: false)
      .firstMatch(prompt);
  if (m == null) return null;
  final w = m.group(1)!.toLowerCase();
  return (_numbers[w] ?? int.parse(w)).clamp(2, 20);
}

/// Points listed in free text: bullet or numbered lines, or "a, b and c"
/// after "cover", "include" or a colon.
List<String> pointsIn(String text) {
  final bullets = [
    for (final line in text.split('\n'))
      if (RegExp(r'^\s*(?:[-*•]|\d+[.)])\s+(.+)$').firstMatch(line) case final m?) m.group(1)!.trim(),
  ];
  if (bullets.length > 1) return bullets;
  final m = RegExp(r'(?:\bcover(?:ing)?\b|\binclud(?:e|ing)\b|\bwith sections?(?: on)?\b|:)\s+([^.\n]+)', caseSensitive: false)
      .firstMatch(text);
  if (m == null) return const [];
  final items = m
      .group(1)!
      .split(RegExp(r',\s*(?:and\s+)?|\s+and\s+|;\s*'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  return items.length > 1 ? items : const [];
}

/// Reads an outline written with "# Title", "## Heading" and "- point".
/// Returns null when the text has no headings.
({String? title, String lead, List<Section> sections})? readOutline(String text) {
  if (!RegExp(r'^#{1,3}\s', multiLine: true).hasMatch(text)) return null;
  String? title;
  final lead = <String>[];
  final sections = <Section>[];
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('# ')) {
      title ??= line.substring(2).trim();
    } else if (RegExp(r'^#{2,3}\s').hasMatch(line)) {
      sections.add(Section(line.replaceFirst(RegExp(r'^#+\s+'), '')));
    } else {
      final point = line.replaceFirst(RegExp(r'^(?:[-*•]|\d+[.)])\s+'), '');
      if (sections.isEmpty) {
        lead.add(point);
      } else {
        sections.last = sections.last.copyWith(points: [...sections.last.points, point]);
      }
    }
  }
  return sections.isEmpty ? null : (title: title, lead: lead.join(' '), sections: sections);
}
