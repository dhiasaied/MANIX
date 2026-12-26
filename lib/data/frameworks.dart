import '../domain/capability.dart';
import '../domain/work.dart';
import 'brief_reader.dart';

/// Section plans the on-device agent fills with a topic. "{t}" is the topic.
/// It has no source of facts, so it never states a figure: a point starting
/// with "Add:" marks a place only the person can fill.
enum Framework {
  pitch(['pitch', 'investor', 'investors', 'startup', 'sell', 'proposal', 'funding'], 'The case for {t}', [
    ('The problem', ['Who feels it: the people {t} is meant for', 'What they do today: the workaround they put up with', 'Add: one real example or quote']),
    ('Our answer', ['In one line: what {t} does differently', 'First use: what someone gets in the first five minutes', 'Why it lasts: the habit it becomes']),
    ('How it works', ['Start: someone signs up or walks in', 'Middle: {t} does the hard part', 'End: they leave with a result they can show']),
    ('Who it is for', ['First: the group that needs it most', 'Next: the neighbours who will ask for it', 'Add: how many people are in the first group']),
    ('How it earns', ['Price: what one customer pays, and how often', 'Cost: what it takes to serve them', 'Add: price and cost per customer']),
    ('What we ask', ['Now: the one thing that moves {t} forward', 'Then: what that makes possible', 'Add: the amount, date or person you need']),
    ('Alternatives', ['Doing nothing: free, but the problem stays', 'Doing it by hand: works once, not every week', 'Add: the closest competitor and how you differ']),
    ('Next twelve months', ['First quarter: a small group uses it', 'Middle of the year: fix what they stumbled on', 'Year end: open {t} to everyone']),
    ('The team', ['Who builds it', 'Who sells it', 'Add: names and one line each']),
  ]),
  lesson(['lesson', 'teach', 'explain', 'class', 'school', 'course', 'students', 'kids', 'workshop'], 'A first lesson on {t}', [
    ('What you will learn', ['Say what {t} is in your own words', 'Spot it in everyday life', 'Try it once with help']),
    ('What do you know already?', ['Write down three words that come to mind', 'Compare with the person next to you', 'Keep the list: we return to it at the end']),
    ('The big idea', ['Name it: {t}', 'Picture it: compare it with something familiar', 'Add: the definition you want remembered']),
    ('One worked example', ['Show the start', 'Do one step at a time, out loud', 'Stop and ask what comes next']),
    ('Your turn', ['Work in pairs for ten minutes', 'Each pair makes one example of {t}', 'Share the most surprising one']),
    ('What to remember', ['Go back to your three words', 'Change the one that is no longer right', 'Tell someone at home about {t}']),
    ('Common mix-ups', ['Two things that look alike', 'How to tell them apart', 'Add: the mistake you see most often']),
    ('Going further', ['A harder example', 'A question with no single answer', 'Add: one book, film or place']),
    ('Quick check', ['One question everyone can answer', 'One question that needs a reason', 'One question to take home']),
  ]),
  report(['report', 'results', 'review', 'quarterly', 'monthly', 'weekly', 'update', 'status'], 'Where {t} stands', [
    ('In short', ['What went well', 'What did not', 'What we decide today']),
    ('What we set out to do', ['The goal for {t}', 'How we said we would measure it', 'Add: the target']),
    ('What happened', ['Add: the main figure, this period and the last', 'What moved it', 'What stayed flat']),
    ('What we learned', ['One thing to keep doing', 'One thing to stop', 'One thing we still do not understand']),
    ('Risks', ['Most likely: the one we already see signs of', 'Most costly: the one we cannot recover from', 'Add: who watches each']),
    ('What comes next', ['This week: the smallest useful step', 'This month: the change people will notice', 'Add: an owner and a date for each']),
    ('Money and time', ['Planned against spent', 'Where the difference comes from', 'Add: the two totals']),
    ('What people said', ['Add: one comment in favour', 'Add: one comment against', 'What both have in common']),
    ('Decisions needed', ['The question', 'The options', 'Our recommendation']),
  ]),
  plan(['plan', 'strategy', 'launch', 'project', 'roadmap', 'organise', 'organize', 'event', 'trip', 'campaign'], 'A plan for {t}', [
    ('What done looks like', ['One sentence anyone can check', 'What is included', 'What is deliberately left out']),
    ('Who is involved', ['Decides: one person', 'Does: the people with their hands on it', 'Knows: everyone who must not be surprised']),
    ('The steps', ['Prepare: gather what {t} needs', 'Try: a small version first', 'Do: the full version', 'Close: thank people and write down what you learned']),
    ('Dates', ['Work back from the last day', 'Leave one free day before it', 'Add: the date that cannot move']),
    ('Budget', ['Must have', 'Nice to have', 'Add: the ceiling']),
    ('What could go wrong', ['Something arrives late: order early, know a second supplier', 'Someone drops out: write down who takes over', 'Nobody comes: ask ten people before you start']),
    ('How people hear about it', ['Before: one clear message', 'During: one place to look', 'After: photos and a thank you']),
    ('Checklist for the day', ['Keys, power, contacts', 'Someone at the door', 'A printed copy of this plan']),
    ('Afterwards', ['What would we repeat?', 'What would we drop?', 'Who needs to be thanked?']),
  ]),
  overview([], '{t}, clearly explained', [
    ('Why it matters', ['Who meets {t}, and when', 'What gets easier once you understand it', 'What happens when it is ignored']),
    ('What it is', ['In one line: {t}', 'What it is often confused with', 'Add: the definition you want to use']),
    ('How it works', ['What goes in', 'What happens to it', 'What comes out']),
    ('An example', ['Add: a case your readers know', 'What was done', 'What changed afterwards']),
    ('Good and less good', ['Strength: what {t} does better than the alternative', 'Limit: where it stops being useful', 'Trade-off: what you give up to have it']),
    ('Where to start', ['Today: something that takes ten minutes', 'This week: something you can show', 'Later: the part that needs help']),
    ('Questions people ask', ['How long does it take?', 'What does it cost?', 'Who can help?']),
    ('Words to know', ['Add: a term and its meaning', 'Add: a second term', 'Add: a third term']),
    ('In the end', ['The one sentence to remember about {t}', 'What to do next', 'Who to ask']),
  ]),
  website([], '{t}, made simple for the people who need it', [
    ('What you get', ['A clear start: we listen before we suggest anything', 'Work you can see: you follow {t} step by step', 'A proper finish: nothing is left half done']),
    ('How it works', ['Tell us: write two lines about what you need', 'We answer: you get a plan and a price', 'We begin: on the day we agreed']),
    ('Why people choose us', ['Add: one thing only you do', 'Add: one thing customers thank you for', 'We answer messages ourselves']),
    ('Questions', ['How soon can you start? Add: your usual delay', 'Can I change my mind? Yes, until work begins', 'Where are you? Add: your address or area']),
    ('Get in touch', ['Add: your email address', 'Add: your phone number', 'Tell us about {t} and we will write back']),
    ('Recent work', ['Add: a first example', 'Add: a second example', 'Add: a third example']),
    ('Prices', ['Small: one visit or one piece', 'Regular: every month', 'Add: your prices']),
    ('Who we are', ['Add: names and what each person does', 'How it started', 'What we care about in {t}']),
    ('Opening hours', ['Add: weekdays', 'Add: weekends', 'Closed on public holidays']),
  ]),
  research([], 'What to find out about {t}, and where', [
    ('What is it, exactly?', ['Agree on a definition before comparing sources', 'Look in: a recent textbook, a standards body, an encyclopedia', 'Note where two definitions of {t} disagree']),
    ('How big is it?', ['Look in: national statistics, trade associations, annual reports', 'Prefer a figure with a year, a place and a method', 'Add: the figure and its source']),
    ('Who is involved?', ['List the organisations that make, sell, use and regulate {t}', 'Look in: company registers, conference programmes, news', 'Add: five names and their role']),
    ('What has changed lately?', ['Search news from the last twelve months', 'Separate announcements from things that already happened', 'Add: three dated events']),
    ('What do people disagree on?', ['Find the best argument on each side', 'Look for who pays for each study', 'Write both positions so that each side would accept them']),
    ('What would change the answer?', ['Name the fact that would overturn your conclusion', 'Look for it on purpose', 'Say how sure you are: low, medium or high']),
    ('What does it cost?', ['Buying, running and ending it', 'Look in: price lists, tenders, user forums', 'Add: a low and a high estimate']),
    ('How do others do it?', ['Pick two places comparable to yours', 'Note what they had that you do not', 'Add: one contact to call']),
    ('What should we do?', ['State the options, including waiting', 'Judge each by the same three criteria', 'Recommend one, and say what it depends on']),
  ]);

  const Framework(this.cues, this.lead, this.parts);
  final List<String> cues;
  final String lead;
  final List<(String, List<String>)> parts;

  static Framework pick(Capability kind, String prompt) {
    if (kind == Capability.website) return website;
    if (kind == Capability.research) return research;
    final words = prompt.toLowerCase().split(RegExp(r'[^a-zà-ÿ]+')).toSet();
    for (final f in [pitch, lesson, report, plan]) {
      if (f.cues.any(words.contains)) return f;
    }
    return overview;
  }

  String leadFor(String topic) => capital(lead.replaceAll('{t}', topic));

  List<Section> build(String topic, int count) => [
        for (final (h, points) in parts.take(count))
          Section(capital(h.replaceAll('{t}', topic)), [for (final p in points) capital(p.replaceAll('{t}', topic))]),
      ];

  /// Supporting points for a heading the person supplied.
  static List<String> support(String heading, String topic) => [
        'In one line: what ${heading.toLowerCase()} means for $topic',
        'What to do about it: one step, one owner',
        'Add: an example or a figure',
      ];
}
