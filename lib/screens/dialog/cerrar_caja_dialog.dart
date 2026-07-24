import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class CerrarCajaDialog extends StatefulWidget {
  final Map<String, dynamic> caja;

  const CerrarCajaDialog({
    super.key,
    required this.caja,
  });

  @override
  State<CerrarCajaDialog> createState() => _CerrarCajaDialogState();
}

class _CerrarCajaDialogState extends State<CerrarCajaDialog> {
  static const Color _red = Color(0xFFDD0330);
  static const Color _wine = Color(0xFF351116);
  static const Color _surface = Color(0xFFF8F4F4);

  final _formKey = GlobalKey<FormState>();
  final _efectivoCtrl = TextEditingController();
  final _nequiCtrl = TextEditingController();
  final _bancolombiaCtrl = TextEditingController();
  final _observacionesCtrl = TextEditingController();

  @override
  void dispose() {
    _efectivoCtrl.dispose();
    _nequiCtrl.dispose();
    _bancolombiaCtrl.dispose();
    _observacionesCtrl.dispose();
    super.dispose();
  }

  double _numero(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _moneda(dynamic value) => CurrencyUtils.formatCop(_numero(value));

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    Navigator.pop<Map<String, dynamic>>(context, {
      'saldo_real_efectivo': CurrencyUtils.parse(_efectivoCtrl.text),
      'saldo_real_nequi': CurrencyUtils.parse(_nequiCtrl.text),
      'saldo_real_bancolombia': CurrencyUtils.parse(_bancolombiaCtrl.text),
      'observaciones_cierre': _observacionesCtrl.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _header(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Saldos esperados por el sistema',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _wine,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _expectedCard(
                                'Efectivo',
                                widget.caja['efectivo'],
                                Icons.payments_rounded,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _expectedCard(
                                'Nequi',
                                widget.caja['nequi'],
                                Icons.phone_android_rounded,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _expectedCard(
                                'Bancolombia',
                                widget.caja['bancolombia'],
                                Icons.account_balance_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Arqueo real del cierre',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _wine,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Ingresa los valores realmente contados o verificados. El reporte comparará estos valores con los esperados.',
                          style: TextStyle(
                            color: Color(0xFF777179),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _moneyField(
                                controller: _efectivoCtrl,
                                label: 'Efectivo contado',
                                icon: Icons.payments_rounded,
                                expected: widget.caja['efectivo'],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _moneyField(
                                controller: _nequiCtrl,
                                label: 'Saldo real Nequi',
                                icon: Icons.phone_android_rounded,
                                expected: widget.caja['nequi'],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _moneyField(
                          controller: _bancolombiaCtrl,
                          label: 'Saldo real Bancolombia',
                          icon: Icons.account_balance_rounded,
                          expected: widget.caja['bancolombia'],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _observacionesCtrl,
                          maxLines: 3,
                          maxLength: 1000,
                          decoration: _decoration(
                            label: 'Observaciones del cierre (opcional)',
                            icon: Icons.notes_rounded,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _actions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
      decoration: const BoxDecoration(
        color: _wine,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _red.withOpacity(0.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.price_check_rounded, color: Colors.white),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cerrar caja',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Arqueo por medio de pago',
                  style: TextStyle(color: Color(0xFFD8C9CC), fontSize: 12.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _expectedCard(String title, dynamic value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEADFE1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: _red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF777179),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            _moneda(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _wine,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _moneyField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required dynamic expected,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: const <TextInputFormatter>[
        ColombianCurrencyInputFormatter(),
      ],
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Ingresa el saldo real';
        }
        if (CurrencyUtils.parse(value) < 0) {
          return 'El valor no puede ser negativo';
        }
        return null;
      },
      decoration: _decoration(
        label: label,
        icon: icon,
        helper: 'Esperado: ${_moneda(expected)}',
      ),
    );
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
    String? helper,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      prefixIcon: Icon(icon, color: _red),
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE6DADB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE6DADB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: _red, width: 1.5),
      ),
    );
  }

  Widget _actions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0E8E9))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: _confirmar,
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 19),
            label: const Text(
              'Cerrar y generar reporte',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
