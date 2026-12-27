enum WeddingPackageTemplate {
  essentials('Garden Essentials', 150, 165000, [
    'Simple stage, entrance and table arrangements',
    'Classic Bangladeshi buffet and refreshments',
    'Four hours of photography and an edited gallery',
    'Sound system and background playlist',
    'One digital invitation design',
  ]),
  signature('Signature Celebration', 250, 295000, [
    'Floral stage, styled entrance and accent lighting',
    'Wedding buffet with dessert and refreshments',
    'Six hours of photography and a highlight film',
    'Sound system and a DJ set',
    'Digital invitation and RSVP link',
  ]),
  grand('Grand Reception', 300, 450000, [
    'Floral stage, entrance installation and table styling',
    'Premium buffet with dessert stations and refreshments',
    'Eight hours of photography and cinematography',
    'Sound and lighting with a DJ set',
    'Digital invitation, RSVP link and guest list tracking',
  ]);

  const WeddingPackageTemplate(
    this.title,
    this.guestLimit,
    this.suggestedPrice,
    this.services,
  );

  final String title;
  final int guestLimit;
  final int suggestedPrice;
  final List<String> services;

  String get guestSummary => 'One event · Up to $guestLimit guests';

  String get description => [
    guestSummary,
    'Venue coordination and setup for the selected date',
    ...services,
    'Couple details, event timeline and planning checklist',
    'Guest seating plan and final headcount review',
    'Package budget and billing overview',
    'Payment record, booking summary and vendor confirmation',
  ].join('\n');
}
