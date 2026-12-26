import '../domain/capability.dart';

/// A starting point with its content already written.
class Template {
  const Template(this.kind, this.title, this.prompt, [this.material = '']);
  final Capability kind;
  final String title;
  final String prompt;
  final String material;
}

/// Short prompts shown under the composer.
const starters = <Capability, List<String>>{
  Capability.slides: ['Make a pitch deck about a repair café for my town', 'Create 5 slides on how tides work for my class', 'Build a presentation of our monthly results'],
  Capability.website: ['Build a website for a small ceramics studio', 'Make a landing page for a weekend bike tour'],
  Capability.docs: ['Write a plan for a street book fair', 'Draft a guide to growing tomatoes on a balcony'],
  Capability.sheet: ['Make a budget for a camping trip: tent 320, food 140, fuel 90', 'Create a tracker for my reading list'],
  Capability.design: ['Design a poster for Open Air Cinema: Friday 9 pm, bring a blanket', 'Make a flyer about the winter market'],
  Capability.game: ['Make a game about a diver collecting 12 pearls', 'Build a hard space game with 15 stars'],
  Capability.research: ['Research electric cargo bikes for small shops', 'Compare ways to heat an old house'],
};

const templates = <Template>[
  Template(Capability.slides, 'How tides work', 'Create a lesson deck about how tides work', '''
# How tides work
Why the sea leaves twice a day and always comes back
## The sea moves on a timetable
- Twice a day: most coasts see two high tides and two low tides
- A little later: each high tide comes about 50 minutes later than the day before
## The Moon pulls
- Gravity: the Moon pulls hardest on the water that is closest to it
- A bulge: water rises on that side, and on the opposite side too
## The Earth turns
- We pass through both bulges as the Earth spins
- High tide: when your coast is inside a bulge
- Low tide: when it is between them
## The Sun joins in
- Spring tides: Sun and Moon in line, bigger tides, at new and full moon
- Neap tides: Sun and Moon at right angles, smaller tides
## Try it at home
- Float a cork in a bowl and tilt it slowly
- Watch: the water piles up on one side and drops on the other
- Ask: what plays the part of the Moon?'''),
  Template(Capability.website, 'Ceramics studio', 'Build a website for Salt & Kiln', '''
# Cups that fit your hand, thrown one at a time
Salt & Kiln is a two-wheel pottery studio. Come and buy a bowl, or come and make one.
## Made this month
- Tea bowls: iron-red clay, white slip, no two rims alike
- Oil bottles: narrow neck, cork from the south
- Big plates: wide enough for a shared salad
## Learn at the wheel
- Saturday mornings: two hours, four people, clay included
- Your first pot: glazed and fired for you, ready in three weeks
## Looking after your pots
- Dishwasher: fine for glazed pieces
- Oven: warm it slowly, never from the fridge
- A chip: bring it back and we will mend it with you
## Visit
- Add: your street and opening hours
- Add: your phone number or email'''),
  Template(Capability.sheet, 'Trip budget', 'Make a spreadsheet for a four-day trip', '''
Item,Quantity,Unit price,Amount
Train tickets,4,38,=B2*C2
Room,3,145,=B3*C3
Breakfast,8,9.5,=B4*C4
Dinner,8,32,=B5*C5
Museum passes,4,18,=B6*C6
Bike hire,2,45,=B7*C7'''),
  Template(Capability.design, 'Open air cinema', 'Design a poster for Open Air Cinema', '- Friday, 9 pm\n- The old harbour wall\n- Bring a blanket'),
  Template(Capability.game, 'Pearl diver', 'Make a game about a pearl diver in the sea collecting 12 pearls'),
  Template(Capability.docs, 'Meeting that ends on time', 'Write a guide to a meeting that ends on time', '''
# A meeting that ends on time
Thirty minutes, one decision, nobody wondering why they came
## Before
- Write the decision you need as a question. If you cannot, send a message instead.
- Invite only the people who can answer it.
- Share what they must read the day before, two pages at most.
## The first five minutes
- Read the question aloud.
- Ask who disagrees with it being the right question.
## The next twenty
- Hear each option once, from the person who knows it best.
- Write every option where everyone can see it.
- Park side topics in a list with a name next to each.
## The last five
- Say the decision in one sentence.
- Agree who does what, and by when.
- End, even if it is early.
## Afterwards
- Send the sentence, the names and the dates within the hour.'''),
  Template(Capability.research, 'Cargo bikes for shops', 'Research electric cargo bikes for small shops'),
  Template(Capability.slides, 'Project kick-off', 'Create a kick-off presentation', '''
# Kick-off
One hour to agree on what we are making
## What done looks like
- Add: the result, in one sentence anyone can check
- Not included: what we will say no to
## Who does what
- Decides: one person
- Makes: the people with their hands on it
- Hears first: everyone affected
## How we work
- Monday: ten minutes, standing
- Thursday: show something, finished or not
- Any day: ask early, not perfectly
## First two weeks
- Week one: try the riskiest part
- Week two: show it to three people who will use it
## Questions before we start
- What worries you most?
- What would make this fun?'''),
  Template(Capability.sheet, 'Garden harvest', 'Make a table of the garden harvest', '''
Crop,Spring kg,Summer kg,Autumn kg
Tomatoes,0,42,11
Courgettes,3,28,6
Lettuce,14,5,9
Beans,2,19,4
Pumpkins,0,0,37'''),
  Template(Capability.design, 'Winter market', 'Design a poster for Winter Market', '- Saturday and Sunday\n- Bread, wool, honey, candles\n- Square opens at 10'),
  Template(Capability.website, 'Weekend bike tour', 'Build a website for a weekend bike tour', '''
# Two days, eighty kilometres, one very good lunch
A slow ride along the coast for people who stop to look at things
## The route
- Saturday: 45 km, flat, sea on your left all day
- Sunday: 35 km, one hill, bakery at the top
## What is included
- A bike that fits: city or electric
- A van for your bags
- Lunch both days, cooked by people who live there
## Good to know
- Fitness: if you can ride for an hour, you can do this
- Rain: we ride in drizzle and wait out storms
- Children: welcome from twelve years old
## Book
- Add: dates and price
- Add: how to reserve'''),
  Template(Capability.game, 'Night courier', 'Make a hard city game about a courier collecting 14 parcels'),
];
