import 'dart:async';

import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:open_filex/open_filex.dart';
import 'package:restaurante_flor_de_liz_pos/core/caja_activa.dart';
import 'package:restaurante_flor_de_liz_pos/core/usuario_activo.dart';
import 'package:restaurante_flor_de_liz_pos/screens/dialog/cerrar_caja_dialog.dart';
import 'package:restaurante_flor_de_liz_pos/services/cajas_services.dart';
import 'package:restaurante_flor_de_liz_pos/services/reporte_caja_pdf_service.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class CierreCajaScreen extends StatefulWidget {
  const CierreCajaScreen({super.key});

  @override
  State<CierreCajaScreen> createState() => _CierreCajaScreenState();
}

class _CierreCajaScreenState extends State<CierreCajaScreen> {
  static const Color _red = Color(0xFFDD0330);
  static const Color _wine = Color(0xFF351116);

  final CajasService _service = CajasService();

  bool _loading = true;
  bool _closing = false;
  Map<String, dynamic>? _cash;

  @override
  void initState() {
    super.initState();
    _loadAssignedCash();
  }

  Future<void> _loadAssignedCash() async {
    if (mounted) setState(() => _loading = true);

    final userId = UsuarioActivo().id;

    try {
      final result = await _service.obtenerCajasAbiertas(idSolicitante: 0

      );
      final rows = result['data'] is List
          ? (result['data'] as List)
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList()
          : <Map<String, dynamic>>[];

      _cash = rows.isNotEmpty ? rows.first : null;

      if (_cash != null) {
        CajaActiva().activarCaja(_cash!);
      } else {
        CajaActiva().limpiar();
      }
    } catch (_) {
      final active = CajaActiva().caja;
      final activeEmployeeId =
          int.tryParse(active?['id_empleado']?.toString() ?? '');

      _cash = active != null &&
              userId != null &&
              activeEmployeeId == userId
          ? Map<String, dynamic>.from(active)
          : null;
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> _closeCash() async {
    if (_closing || _cash == null) return;

    final audit = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CerrarCajaDialog(caja: _cash!),
    );

    if (audit == null || !mounted) return;

    setState(() => _closing = true);
    final closeNotification = _showNotification(
      message: 'Generando reporte de caja',
      loading: true,
    );

    try {
      final result = await _service.cerrarCaja(
        idCaja: (_cash!['id'] as num).toInt(),
        idEmpleado: UsuarioActivo().id!,
        saldoRealEfectivo:
            (audit['saldo_real_efectivo'] as num).toDouble(),
        saldoRealNequi: (audit['saldo_real_nequi'] as num).toDouble(),
        saldoRealDaviplata:
            (audit['saldo_real_daviplata'] as num).toDouble(),
        observacionesCierre:
            audit['observaciones_cierre']?.toString() ?? '',
      );

      if (!mounted) {
        closeNotification();
        return;
      }

      if (result['success'] != true) {
        closeNotification();
        setState(() => _closing = false);
        _message(result['error']?.toString() ?? 'No se pudo cerrar la caja');
        return;
      }

      final report = result['reporte'] is Map
          ? Map<String, dynamic>.from(result['reporte'] as Map)
          : <String, dynamic>{};

      CajaActiva().limpiar();
      setState(() {
        _cash = null;
        _closing = false;
      });

      unawaited(
        _generateAndOpenReport(
          report: report,
          closeNotification: closeNotification,
        ),
      );
    } catch (error) {
      closeNotification();
      if (!mounted) return;
      setState(() => _closing = false);
      _message('Error al cerrar la caja: $error');
    }
  }

  Future<void> _generateAndOpenReport({
    required Map<String, dynamic> report,
    required VoidCallback closeNotification,
  }) async {
    try {
      final path = await ReporteCajaPdfService().generarReporteCajaDiario(report);
      closeNotification();
      if (!mounted) return;

      _showNotification(
        message: 'Caja cerrada y reporte generado',
        icon: Icons.check_circle_rounded,
        color: const Color(0xFF2E7D32),
        duration: const Duration(seconds: 4),
      );
      await OpenFilex.open(path);
    } catch (error) {
      closeNotification();
      if (!mounted) return;
      _showNotification(
        message: 'Caja cerrada, pero el PDF no pudo abrirse',
        icon: Icons.warning_amber_rounded,
        color: Colors.orange.shade800,
        duration: const Duration(seconds: 6),
      );
      _message('No se pudo generar el PDF local: $error');
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = AppResponsive.pagePaddingFor(constraints.maxWidth);
        return Container(
          key: const ValueKey('cierre_caja_cajero'),
          width: double.infinity,
          height: double.infinity,
          padding: padding,
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - padding.vertical)
                    .clamp(0.0, double.infinity)
                    .toDouble(),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: _red))
                    : _cash == null
                        ? _emptyState()
                        : _closing
                            ? _closingState()
                            : _cashCard(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState() {
    return Center(
      key: const ValueKey('sin_caja'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: _cardDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: _red.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.point_of_sale_rounded,
                  size: 40,
                  color: _red,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'No tienes una caja abierta asignada',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _wine,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Un administrador debe crear la caja y asignarla a tu usuario antes de iniciar el turno.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF777179), height: 1.4),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: _loadAssignedCash,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Actualizar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _red,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cashCard() {
    final cash = _cash!;

    return Center(
      key: const ValueKey('caja_activa'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: _cardDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _wine,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.lock_clock_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  SizedBox(
                    width: AppResponsive.clampDouble(
                      MediaQuery.sizeOf(context).width - 140,
                      220,
                      470,
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cierre de caja del turno',
                          style: TextStyle(
                            color: _wine,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Solo puedes consultar y cerrar la caja asignada a tu usuario.',
                          style: TextStyle(color: Color(0xFF777179)),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF7EE),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 9, color: Color(0xFF2E7D32)),
                        SizedBox(width: 7),
                        Text(
                          'Caja activa',
                          style: TextStyle(
                            color: Color(0xFF2E7D32),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _infoTile(
                    'Efectivo esperado',
                    cash['efectivo'],
                    Icons.payments_rounded,
                  ),
                  _infoTile(
                    'Nequi esperado',
                    cash['nequi'],
                    Icons.phone_android_rounded,
                  ),
                  _infoTile(
                    'Bancolombia esperado',
                    cash['bancolombia'],
                    Icons.account_balance_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F4F4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEADFE1)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_rounded, color: _red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${cash['empleado'] ?? UsuarioActivo().nombre ?? 'Cajero'} · Apertura: ${cash['fecha_apertura'] ?? ''}',
                        style: const TextStyle(
                          color: _wine,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _closeCash,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.price_check_rounded),
                  label: const Text(
                    'Ingresar saldos reales y cerrar caja',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _closingState() {
    return Center(
      key: const ValueKey('cerrando_caja'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.all(34),
          decoration: _cardDecoration(),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 58,
                height: 58,
                child: CircularProgressIndicator(
                  strokeWidth: 5,
                  color: _red,
                  backgroundColor: Color(0xFFFFE1E7),
                ),
              ),
              SizedBox(height: 22),
              Text(
                'Cerrando caja',
                style: TextStyle(
                  color: _wine,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Estamos consolidando movimientos y preparando el reporte PDF.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF777179), height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoTile(String label, dynamic value, IconData icon) {
    return Container(
      width: 245,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEADFE1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _red.withOpacity(0.09),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: _red, size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF777179),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyUtils.formatCop(_number(value)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _wine,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFEDE3E3)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x12000000),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
      ],
    );
  }

  VoidCallback _showNotification({
    required String message,
    bool loading = false,
    IconData? icon,
    Color color = const Color(0xFF7A4423),
    Duration? duration,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    var removed = false;

    void close() {
      if (removed) return;
      removed = true;
      entry.remove();
    }

    entry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        right: 24,
        bottom: 24,
        child: Material(
          color: Colors.transparent,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 18, end: 0),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            builder: (_, value, child) => Transform.translate(
              offset: Offset(value, 0),
              child: Opacity(
                opacity: ((18 - value) / 18).clamp(0.0, 1.0),
                child: child,
              ),
            ),
            child: Container(
              width: AppResponsive.clampDouble(
                MediaQuery.sizeOf(overlayContext).width - 48,
                260,
                390,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: color.withOpacity(0.16)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.16),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: loading
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.6,
                                color: color,
                              ),
                            )
                          : Icon(icon ?? Icons.info_rounded, color: color),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    if (duration != null) Future.delayed(duration, close);
    return close;
  }
}
