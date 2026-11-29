enum EntryType {
  quick('quick', 'Quick', 'Daily note'),
  star('star', 'STAR-E', 'Key task'),
  reflect('reflect', 'Reflection', 'Lesson learnt'),
  calc('calc', 'Calculation', 'Working out'),
  design('design', 'Design', 'Drawing or CAD');

  final String key;
  final String label;
  final String subtitle;

  const EntryType(this.key, this.label, this.subtitle);

  static EntryType fromKey(String? key) {
    switch (key) {
      case 'star':
        return EntryType.star;
      case 'reflect':
        return EntryType.reflect;
      case 'calc':
        return EntryType.calc;
      case 'design':
        return EntryType.design;
      case 'quick':
      default:
        return EntryType.quick;
    }
  }

  List<EntrySectionDefinition> get sections {
    switch (this) {
      case EntryType.star:
        return const [
          EntrySectionDefinition('s', 'Situation', 3),
          EntrySectionDefinition('t', 'Task', 3),
          EntrySectionDefinition('a', 'Action', 3),
          EntrySectionDefinition('r', 'Result', 3),
          EntrySectionDefinition('e', 'Evaluation', 3),
        ];
      case EntryType.reflect:
        return const [
          EntrySectionDefinition('w', 'What?', 3),
          EntrySectionDefinition('sw', 'So what?', 3),
          EntrySectionDefinition('nw', 'Now what?', 3),
        ];
      case EntryType.calc:
        return const [
          EntrySectionDefinition('cp', 'Purpose', 3),
          EntrySectionDefinition('ci', 'Inputs and assumptions', 3),
          EntrySectionDefinition('cm', 'Method and standards', 3),
          EntrySectionDefinition('cr', 'Result', 3),
          EntrySectionDefinition('cc', 'How you checked it', 3),
        ];
      case EntryType.design:
        return const [
          EntrySectionDefinition('dr', 'Requirement', 3),
          EntrySectionDefinition('dk', 'Concept and sketch notes', 3),
          EntrySectionDefinition('dd', 'Key decisions and why', 3),
          EntrySectionDefinition('ds', 'Standards and codes used', 3),
          EntrySectionDefinition('dn', 'Drawing number and revision', 2),
        ];
      case EntryType.quick:
        return const [
          EntrySectionDefinition('text', 'What did you do?', 6),
        ];
    }
  }

  String get titlePlaceholder {
    switch (this) {
      case EntryType.star:
        return 'For example, selected the bearing for a pump replacement';
      case EntryType.reflect:
        return 'For example, misread a tolerance on the drawing';
      case EntryType.calc:
        return 'For example, shaft sizing for the conveyor drive';
      case EntryType.design:
        return 'For example, mounting bracket for the pump motor';
      case EntryType.quick:
        return '';
    }
  }
}

class EntrySectionDefinition {
  final String key;
  final String label;
  final int defaultRows;

  const EntrySectionDefinition(this.key, this.label, this.defaultRows);
}
