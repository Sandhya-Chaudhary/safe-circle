class Contact {
  final String id;
  final String name;
  final String phone;
  const Contact(this.name, this.phone, {this.id = ''});

  Map<String, dynamic> toJson() => {'name': name, 'phone': phone};

  factory Contact.fromJson(Map<String, dynamic> j, String id) =>
      Contact(j['name'] as String, j['phone'] as String, id: id);
}
