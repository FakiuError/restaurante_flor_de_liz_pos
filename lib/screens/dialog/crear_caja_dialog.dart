import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/services/cajas_services.dart';
import 'package:restaurante_flor_de_liz_pos/core/usuario_activo.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class CrearCajaDialog extends StatefulWidget {
  const CrearCajaDialog({Key? key}) : super(key: key);

  @override
  State<CrearCajaDialog> createState() => _CrearCajaDialogState();
}

class _CrearCajaDialogState extends State<CrearCajaDialog> {
  final _baseCtrl = TextEditingController(text: CurrencyUtils.formatControllerValue(0));
  final _bancolombiaCtrl = TextEditingController(text: CurrencyUtils.formatControllerValue(0));
  final _nequiCtrl = TextEditingController(text: CurrencyUtils.formatControllerValue(0));
  final _daviplataCtrl = TextEditingController(text: CurrencyUtils.formatControllerValue(0));
  final _obsCtrl = TextEditingController();

  bool _guardando = false;
  final _service = CajasService();

  Future<void> _guardar() async {
    setState(() => _guardando = true);

    final ok = await _service.crearCaja(
      idEmpleado: UsuarioActivo().id!,
      saldoBase: CurrencyUtils.parse(_baseCtrl.text),
      nequi: CurrencyUtils.parse(_nequiCtrl.text),
      daviplata: CurrencyUtils.parse(_daviplataCtrl.text),
      bancolombia: CurrencyUtils.parse(_bancolombiaCtrl.text),
      observaciones: _obsCtrl.text,
    );

    setState(() => _guardando = false);

    if (ok) {
      Navigator.pop(context, true);
    }
  }

  @override
  void dispose() {
    _baseCtrl.dispose();
    _bancolombiaCtrl.dispose();
    _nequiCtrl.dispose();
    _daviplataCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva caja'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _input(_baseCtrl, 'Saldo base', money: true),
            _input(_nequiCtrl, 'Nequi inicial', money: true),
            _input(_bancolombiaCtrl, 'Bancolombia inicial', money: true),
            _input(_daviplataCtrl, 'Daviplata inicial', money: true),
            _input(_obsCtrl, 'Observaciones'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(
            foregroundColor: Colors.black,
          ),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _guardando ? null : _guardar,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFdd0330),
            foregroundColor: Colors.white,
          ),
          child: _guardando
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          )
              : const Text('Crear'),
        ),
      ],
    );
  }

  Widget _input(TextEditingController c, String label, {bool money = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: money ? TextInputType.number : TextInputType.text,
        inputFormatters: money ? const [ColombianCurrencyInputFormatter()] : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: money ? '\$ 0' : null,
          floatingLabelStyle: const TextStyle(
            color: Colors.black,
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(
              color: Colors.black, 
              width: 2.0,
            ),
          ),
        ),
      ),
    );
  }
}
