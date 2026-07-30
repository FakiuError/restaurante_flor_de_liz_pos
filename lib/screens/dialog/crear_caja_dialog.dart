import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/services/cajas_services.dart';
import 'package:restaurante_flor_de_liz_pos/core/usuario_activo.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class CrearCajaDialog extends StatefulWidget {
  const CrearCajaDialog({super.key});

  @override
  State<CrearCajaDialog> createState() => _CrearCajaDialogState();
}

class _CrearCajaDialogState extends State<CrearCajaDialog> {
  final _baseCtrl = TextEditingController(
    text: CurrencyUtils.formatControllerValue(0),
  );
  final _nequiCtrl = TextEditingController(
    text: CurrencyUtils.formatControllerValue(0),
  );
  final _daviplataCtrl = TextEditingController(
    text: CurrencyUtils.formatControllerValue(0),
  );
  final _obsCtrl = TextEditingController();

  bool _guardando = false;
  final _service = CajasService();

  Future<void> _guardar() async {
    if (_guardando) return;
    setState(() => _guardando = true);

    final ok = await _service.crearCaja(
      idEmpleado: UsuarioActivo().id!,
      saldoBase: CurrencyUtils.parse(_baseCtrl.text),
      nequi: CurrencyUtils.parse(_nequiCtrl.text),
      daviplata: CurrencyUtils.parse(_daviplataCtrl.text),
      observaciones: _obsCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _guardando = false);

    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo crear la caja')),
      );
    }
  }

  @override
  void dispose() {
    _baseCtrl.dispose();
    _nequiCtrl.dispose();
    _daviplataCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Nueva caja',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 430.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Registra los saldos con los que inicia el turno.',
                style: TextStyle(color: Color(0xFF777179)),
              ),
            ),
            const SizedBox(height: 16),
            _input(_baseCtrl, 'Saldo base en efectivo', money: true),
            _input(_nequiCtrl, 'Nequi inicial', money: true),
            _input(_daviplataCtrl, 'Daviplata inicial', money: true),
            _input(_obsCtrl, 'Observaciones'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: Colors.black),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _guardando ? null : _guardar,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFDD0330),
            foregroundColor: Colors.white,
          ),
          child: _guardando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Crear'),
        ),
      ],
    );
  }

  Widget _input(TextEditingController controller, String label, {bool money = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: money ? TextInputType.number : TextInputType.text,
        inputFormatters: money ? const [ColombianCurrencyInputFormatter()] : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: money ? '\$ 0' : null,
          filled: true,
          fillColor: const Color(0xFFF8F4F4),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDD0330), width: 1.5),
          ),
        ),
      ),
    );
  }
}
