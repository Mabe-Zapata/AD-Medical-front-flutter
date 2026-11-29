/// Where a slot or an appointment is attended: its consultorio and that consultorio's sede.
/// The API names it (consultorios, sedes); the portal only shows it.
class Place {
  const Place({
    required this.consultorioId,
    required this.consultorioName,
    required this.sedeId,
    required this.sedeName,
  });

  final String consultorioId;
  final String consultorioName;
  final String sedeId;
  final String sedeName;
}
