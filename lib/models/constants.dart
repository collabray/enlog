class AppConstants {
  static const String appKey = 'englog.v1';
  static const String themeKey = 'englog.theme';

  static const List<String> defaultCompetencies = [
    'Technical knowledge and application',
    'Design and problem solving',
    'Project, resource and time management',
    'Communication and teamwork',
    'Health, safety and environment',
    'Professional ethics and the law',
    'Professional development (CPD)',
  ];

  static const int maxFileSizeBytes = 15 * 1024 * 1024; // 15 MB
  static const int maxFilesPerEntry = 12;
  static const int maxRefsPerEntry = 20;
  static const int maxImageDimension = 2000;

  static const Map<String, String> sectionHints = {
    'text': 'Tasks done, measurements taken, calculations, drawings, meetings, site visits...',
    's': 'The context: the project, site, machine or problem.',
    't': 'Your own responsibility or goal in that situation.',
    'a': 'What you did: methods, calculations, tools, standards and codes used.',
    'r': 'The outcome. Add numbers where you can: cost, time, efficiency, safety.',
    'e': 'What went well, what you would do differently, what you learnt.',
    'w': 'What happened? Describe the event or problem factually.',
    'sw': 'Why does it matter? What did you realise or learn?',
    'nw': 'What will you do differently next time?',
    'cp': 'What were you working out, and why? For example, the shaft diameter for a 5 kW motor.',
    'ci': 'Loads, dimensions, material properties, safety factors and the assumptions you made.',
    'cm': 'The formula, standard or software used. For example, von Mises stress, BS 5950, an Excel sheet.',
    'cr': 'The answer, with units. Compare it with the limit or requirement.',
    'cc': 'How you checked it: hand check, a second method, software, or review by a senior engineer.',
    'dr': 'What the design had to achieve: function, loads, space, cost, safety.',
    'dk': 'The options you considered and the one you chose. Attach a sketch or screenshot below.',
    'dd': 'The main choices (material, size, process) and the reason for each.',
    'ds': 'Standards, codes and company procedures you applied.',
    'dn': 'The drawing or model number and revision, for example PS-101 Rev B.',
  };

  static const List<EntryTemplate> templates = [
    EntryTemplate(
      name: 'Site visit',
      keywords: ['technical', 'safety'],
      text: 'Site visit: \nPurpose: \nWhat I saw or measured: \nProblems found and what was done: \nPeople I worked with: ',
    ),
    EntryTemplate(
      name: 'Inspection',
      keywords: ['technical', 'safety'],
      text: 'Inspection of: \nStandard or checklist used: \nFindings: \nCorrective action or recommendation: ',
    ),
    EntryTemplate(
      name: 'Test or commissioning',
      keywords: ['technical'],
      text: 'Test of: \nProcedure followed: \nReadings or results: \nPass or fail, and next step: ',
    ),
    EntryTemplate(
      name: 'Meeting',
      keywords: ['communication', 'management'],
      text: 'Meeting with: \nTopic: \nDecisions made: \nMy actions: ',
    ),
    EntryTemplate(
      name: 'Safety talk or audit',
      keywords: ['safety'],
      text: 'Activity: \nHazards identified: \nControls put in place: \nFollow-up: ',
    ),
    EntryTemplate(
      name: 'Report or document',
      keywords: ['communication'],
      text: 'Document: \nMy part: \nWho reviewed it: \nWhat I learnt: ',
    ),
    EntryTemplate(
      name: 'Training or reading',
      keywords: ['development'],
      text: 'Course, standard or book: \nKey points I learnt: \nHow I will use it at work: ',
    ),
    EntryTemplate(
      name: 'Design work',
      keywords: ['design'],
      text: 'Design task: \nRequirement: \nWhat I produced (drawing, model, calculation): \nOpen questions: ',
    ),
  ];
}

class EntryTemplate {
  final String name;
  final List<String> keywords;
  final String text;

  const EntryTemplate({
    required this.name,
    required this.keywords,
    required this.text,
  });
}
