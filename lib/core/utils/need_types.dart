/// Maps UI labels to backend `needType` enum values.
class NeedTypes {
  NeedTypes._();

  static const apiValues = [
    'Transport',
    'Activity',
    'Restaurant',
    'Hotel',
    'Other Service',
  ];

  static const uiOptions = [
    'Transport',
    'Activity',
    'Restaurant',
    'Hotel',
    'Other Service',
  ];

  static String toApi(String label) {
    switch (label.trim()) {
      case 'Transport':
        return 'Transport';
      case 'Activity':
      case 'Guide & Tour':
      case 'Equipment':
        return 'Activity';
      case 'Restaurant':
      case 'Food & Catering':
        return 'Restaurant';
      case 'Hotel':
      case 'Accommodation':
        return 'Hotel';
      case 'Other Service':
        return 'Other Service';
      default:
        return label;
    }
  }

  static String toUi(String apiValue) {
    switch (apiValue) {
      case 'Transport':
        return 'Transport';
      case 'Activity':
        return 'Activity';
      case 'Restaurant':
        return 'Restaurant';
      case 'Hotel':
        return 'Hotel';
      case 'Other Service':
        return 'Other Service';
      default:
        return apiValue;
    }
  }
}
