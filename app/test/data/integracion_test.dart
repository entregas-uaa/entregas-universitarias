// Prueba contra un servidor real. Si no defines las variables, se omite.
//
//   PRUEBA_API=http://127.0.0.1:8000 PRUEBA_CLAVE=<contraseña> \
//     flutter test test/data/integracion_test.dart
//
// Necesita tres cuentas ya creadas, todas con la misma contraseña:
// ana@ejemplo.test y beto@ejemplo.test (usuarios) y oscar@ejemplo.test (operador).
import 'dart:io';
import 'dart:typed_data';

import 'package:entregas_app/data/data.dart';
import 'package:flutter_test/flutter_test.dart';

final _urlApi = Platform.environment['PRUEBA_API'];
final _clave = Platform.environment['PRUEBA_CLAVE'];

/// Un cliente con su sesión ya iniciada.
class _Sesion {
  _Sesion(this.api)
    : auth = AuthRepository(api),
      entregas = EntregasRepository(api),
      categorias = CategoriasRepository(api);

  final ApiClient api;
  final AuthRepository auth;
  final EntregasRepository entregas;
  final CategoriasRepository categorias;
}

Future<_Sesion> _entrar(String correo) async {
  final sesion = _Sesion(ApiClient(urlBase: _urlApi));
  await sesion.auth.login(correo: correo, password: _clave!);
  return sesion;
}

void main() {
  final omitir = (_urlApi == null || _clave == null)
      ? 'Define PRUEBA_API y PRUEBA_CLAVE para probar contra un servidor real.'
      : null;

  test(
    'flujo completo contra el servidor',
    skip: omitir,
    timeout: const Timeout(Duration(minutes: 3)),
    () async {
      final marca = DateTime.now().millisecondsSinceEpoch;
      final ana = await _entrar('ana@ejemplo.test');
      final beto = await _entrar('beto@ejemplo.test');
      final oscar = await _entrar('oscar@ejemplo.test');

      // Sesión y categorías
      expect((await ana.auth.me()).esOperador, isFalse);
      expect((await oscar.auth.me()).esOperador, isTrue);
      final categorias = await ana.categorias.listar();
      expect(categorias, hasLength(3));

      // Ana crea, busca, edita y cancela
      final a = await ana.entregas.crear(
        NuevaEntrega(
          categoriaId: categorias.first.id,
          descripcion: 'Prueba de la capa de datos $marca',
          esFragil: false,
          origenDescripcion: 'Biblioteca',
          destinoDescripcion: 'Edificio 3',
        ),
      );
      expect(a.estado, EstadoEntrega.pendiente);
      expect(a.historial.single.tipoEvento, 'creacion');
      expect(a.creadaEn.isUtc, isTrue);

      final encontradas = await ana.entregas.listar(texto: '$marca');
      expect(encontradas.map((e) => e.id), [a.id]);

      final editada = await ana.entregas.editar(
        a.id,
        descripcion: 'Editada $marca',
      );
      expect(editada.descripcion, 'Editada $marca');
      expect(editada.historial.last.tipoEvento, 'edicion');

      final c = await ana.entregas.crear(
        NuevaEntrega(
          categoriaId: categorias.last.id,
          descripcion: 'Para cancelar $marca',
          esFragil: false,
          origenDescripcion: 'Rectoría',
          destinoDescripcion: 'Edificio 1',
        ),
      );
      expect((await ana.entregas.cancelar(c.id)).cancelada, isTrue);
      await expectLater(
        ana.entregas.cancelar(c.id),
        throwsA(
          isA<ApiException>().having((e) => e.conflicto, 'conflicto', isTrue),
        ),
      );

      // Beto no ve lo ajeno
      expect(await beto.entregas.listar(texto: '$marca'), isEmpty);
      await expectLater(
        beto.entregas.obtener(a.id),
        throwsA(
          isA<ApiException>().having((e) => e.sinPermiso, 'sinPermiso', isTrue),
        ),
      );

      // Oscar (operador) avanza la entrega
      expect(await oscar.entregas.listar(texto: '$marca'), hasLength(2));
      final aceptada = await oscar.entregas.aceptar(a.id);
      expect(aceptada.estado, EstadoEntrega.aceptada);
      expect(aceptada.operador?.nombre, isNotEmpty);
      final enTraslado = await oscar.entregas.registrarRecoleccion(
        a.id,
        nota: 'Sobre sellado',
      );
      expect(enTraslado.estado, EstadoEntrega.enTraslado);
      await expectLater(
        oscar.entregas.entregar(a.id, receptorNombre: '   '),
        throwsA(isA<ApiException>().having((e) => e.codigo, 'codigo', 422)),
      );
      final entregada = await oscar.entregas.entregar(
        a.id,
        receptorNombre: 'María López',
      );
      expect(entregada.estado, EstadoEntrega.entregada);
      expect(entregada.receptorNombre, 'María López');

      // Entrega frágil: impacto y foto
      final f = await ana.entregas.crear(
        NuevaEntrega(
          categoriaId: categorias.last.id,
          descripcion: 'Frágil $marca',
          esFragil: true,
          origenDescripcion: 'Almacén',
          destinoDescripcion: 'Laboratorio',
          origenLat: 21.9157,
          origenLng: -102.3187,
        ),
      );
      expect(f.origenLat, 21.9157);
      await oscar.entregas.aceptar(f.id);
      await oscar.entregas.registrarRecoleccion(f.id);
      final impacto = await oscar.entregas.reportarImpacto(f.id, 18.4);
      expect(impacto.intensidad, 18.4);

      final foto = Uint8List.fromList([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        ...List.filled(200, 7),
      ]);
      final evidencia = await oscar.entregas.subirEvidencia(
        f.id,
        foto,
        nombreArchivo: 'captura.png',
      );
      expect(evidencia.tipoMime, 'image/png');
      expect(await ana.entregas.descargarEvidencia(evidencia.id), foto);
      await expectLater(
        oscar.entregas.subirEvidencia(f.id, Uint8List.fromList([1, 2, 3, 4])),
        throwsA(isA<ApiException>().having((e) => e.codigo, 'codigo', 422)),
      );
      await expectLater(
        oscar.entregas.subirEvidencia(f.id, Uint8List(3 * 1024 * 1024)),
        throwsA(isA<ApiException>().having((e) => e.codigo, 'codigo', 413)),
      );
      await oscar.entregas.entregar(f.id, receptorNombre: 'Luis Pérez');

      final detalle = await ana.entregas.obtener(f.id);
      expect(detalle.evidencias, hasLength(1));
      expect(detalle.historial.map((h) => h.tipoEvento), contains('impacto'));

      // Errores
      final sinSesion = ApiClient(urlBase: _urlApi);
      await expectLater(
        EntregasRepository(sinSesion).listar(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.sesionInvalida,
            'sesionInvalida',
            isTrue,
          ),
        ),
      );
      await expectLater(
        ana.entregas.obtener(2147483000),
        throwsA(
          isA<ApiException>().having((e) => e.noExiste, 'noExiste', isTrue),
        ),
      );
      await expectLater(
        EntregasRepository(ApiClient(urlBase: 'http://127.0.0.1:9')).listar(),
        throwsA(isA<SinConexionException>()),
      );
    },
  );
}
