enum WeddingManagerStep {
  details('Couple Details'),
  venue('Venue Selection'),
  package('Package Selection'),
  decoration('Decoration'),
  catering('Catering Menu'),
  guests('Guest Management'),
  photography('Photography'),
  entertainment('Entertainment'),
  checklist('Planning Checklist'),
  budget('Budget Tracking'),
  invitation('Digital Invitation'),
  payment('Payment & Receipts'),
  summary('Summary & Confirm');

  const WeddingManagerStep(this.title);

  final String title;
  int get number => index + 1;
}
