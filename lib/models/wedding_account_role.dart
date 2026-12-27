enum WeddingAccountRole {
  client,
  vendor,
  admin;

  static WeddingAccountRole fromDatabase(Object? value) => switch (value) {
    'client' => client,
    'vendor' => vendor,
    'admin' => admin,
    _ => throw const FormatException(
      'Wedding account role is missing or invalid.',
    ),
  };
}

typedef WeddingAccountCounts = ({int clients, int vendors});
