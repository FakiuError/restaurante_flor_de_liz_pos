class CajaActiva {
  static final CajaActiva _instance = CajaActiva._internal();

  factory CajaActiva() => _instance;

  CajaActiva._internal();

  Map<String, dynamic>? _caja;

  Map<String, dynamic>? get caja => _caja;
  bool get tieneCajaActiva => _caja != null;

  int? get idCaja => _caja?['id'];
  int? get idEmpleado => _caja?['id_empleado'];
  String? get nombreEmpleado => _caja?['empleado'];

  double get efectivo => (_caja?['efectivo'] ?? 0).toDouble();
  double get nequi => (_caja?['nequi'] ?? 0).toDouble();
  double get daviplata => (_caja?['daviplata'] ?? 0).toDouble();

  void activar(Map<String, dynamic> caja) {
    _caja = Map<String, dynamic>.from(caja);
  }

  void activarCaja(Map<String, dynamic> caja) {
    activar(caja);
  }

  void actualizarSaldos({
    double? efectivo,
    double? nequi,
    double? daviplata,
  }) {
    if (_caja == null) return;

    _caja = {
      ..._caja!,
      if (efectivo != null) 'efectivo': efectivo,
      if (nequi != null) 'nequi': nequi,
      if (daviplata != null) 'daviplata': daviplata,
    };
  }

  void actualizarDesdeBackend(Map<String, dynamic> nuevaCaja) {
    if (_caja == null) return;

    _caja = {
      ..._caja!,
      ...nuevaCaja,
    };
  }

  void limpiar() {
    _caja = null;
  }
}
