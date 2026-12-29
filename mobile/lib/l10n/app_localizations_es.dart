// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get languageName => 'Español';

  @override
  String get ok => 'Aceptar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get back => 'Atrás';

  @override
  String get retry => 'Reintentar';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get create => 'Crear';

  @override
  String get copy => 'Copiar';

  @override
  String get copied => 'Copiado';

  @override
  String get share => 'Compartir';

  @override
  String get rename => 'Cambiar nombre';

  @override
  String get edit => 'Editar';

  @override
  String get more => 'Más';

  @override
  String get info => 'Información';

  @override
  String get done => 'Listo';

  @override
  String get never => 'Nunca';

  @override
  String get select => 'Seleccionar';

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get reset => 'Restablecer';

  @override
  String get discard => 'Descartar';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get verify => 'Verificar';

  @override
  String get date => 'Fecha';

  @override
  String get folder => 'Carpeta';

  @override
  String get location => 'Ubicación';

  @override
  String get dimensions => 'Detalles';

  @override
  String get version => 'Versión';

  @override
  String get admin => 'administrador';

  @override
  String selectedCount(int count) {
    return 'Seleccionados: $count';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      many: '$count elementos',
      one: '1 elemento',
      zero: 'Vacía',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas',
      many: '$count carpetas',
      one: '$count carpeta',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      many: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Cronología';

  @override
  String get navFolders => 'Carpetas';

  @override
  String get navBackup => 'Copia de seguridad';

  @override
  String get navMore => 'Más';

  @override
  String get errNetwork =>
      'No se puede conectar con el servidor. Comprueba tu conexión y la dirección del servidor.';

  @override
  String get errGeneric => 'Algo salió mal.';

  @override
  String get errForbidden => 'No tienes permiso para hacer eso.';

  @override
  String get errNotFound => 'No encontrado.';

  @override
  String get errQuota => 'Se ha superado la cuota de almacenamiento.';

  @override
  String get errUnsupported => 'Este tipo de archivo no es compatible.';

  @override
  String errTooMany(int seconds) {
    return 'Demasiados intentos. Vuelve a intentarlo en $seconds s.';
  }

  @override
  String get errIpBlocked =>
      'El administrador del servidor ha bloqueado esta dirección.';

  @override
  String get errIpNotAllowed =>
      'Esta cuenta no se puede usar desde esta dirección. Las direcciones permitidas se configuran en la app web.';

  @override
  String get errCaptcha =>
      'La comprobación de inicio de sesión ha fallado. Vuelve a intentarlo.';

  @override
  String get errInvalidName =>
      'Nombre no válido. No uses \"/\" ni un punto al principio.';

  @override
  String get errInvalidUrl => 'Introduce una dirección de servidor válida.';

  @override
  String get errNoToken => 'El servidor no ha devuelto un token de sesión.';

  @override
  String get errGalleryPermission =>
      'Se ha denegado el acceso a la galería de fotos. Permítelo en los ajustes del sistema.';

  @override
  String get galleryLimitedTitle => 'La aplicación no ve todas las fotos';

  @override
  String get galleryLimitedText =>
      'Android solo le da las fotos que seleccionaste, o ninguna. Para elegir álbumes y copiarlo todo, permite todas las fotos: Permisos > Fotos y vídeos > Permitir todo.';

  @override
  String get connectToServer => 'Conéctate a tu servidor';

  @override
  String get connectHint => 'Introduce la dirección de tu servidor PhotoRack.';

  @override
  String get serverUrl => 'Dirección del servidor';

  @override
  String get httpWarning =>
      'Esta conexión no está cifrada (http). Tu contraseña y tus fotos pueden ser interceptadas. Úsala solo en una red local de confianza.';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get username => 'Nombre de usuario';

  @override
  String get password => 'Contraseña';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String get server2faNote =>
      'Este servidor exige autenticación de dos factores.';

  @override
  String get twoFaTitle => 'Autenticación de dos factores';

  @override
  String get twoFaLoginHint =>
      'Introduce el código de 6 dígitos de tu app de autenticación o un código de recuperación.';

  @override
  String get twoFaCodeOrRecovery => 'Código o código de recuperación';

  @override
  String get twoFaCode => 'Código de 6 dígitos';

  @override
  String get twoFaRequiredTitle => 'Configura la autenticación de dos factores';

  @override
  String get twoFaRequiredBody =>
      'El servidor exige autenticación de dos factores. Configúrala ahora para seguir usando PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Confirma tu contraseña para generar un secreto para tu app de autenticación.';

  @override
  String get twoFaScanInstructions =>
      'Escanea el código QR con una app de autenticación o introduce el secreto manualmente. Después escribe el código de 6 dígitos.';

  @override
  String get twoFaSecretLabel => 'Clave secreta';

  @override
  String get verifyAndEnable => 'Verificar y activar';

  @override
  String get currentPassword => 'Contraseña actual';

  @override
  String get recoveryCodesTitle => 'Códigos de recuperación';

  @override
  String get recoveryCodesHint =>
      'Guarda estos códigos en un lugar seguro. Cada uno se puede usar una vez si pierdes el acceso a tu app de autenticación. No se volverán a mostrar.';

  @override
  String get recoverySaved => 'He guardado los códigos';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get logoutConfirm => '¿Cerrar sesión en este dispositivo?';

  @override
  String get scope => 'Ámbito';

  @override
  String get scopeAll => 'Todas las fotos';

  @override
  String get scopePersonal => 'Personal';

  @override
  String get scopeShared => 'Compartido';

  @override
  String get search => 'Buscar';

  @override
  String get timelineEmpty => 'Aún no hay fotos';

  @override
  String get timelineEmptyHint =>
      'Sube fotos o activa la copia de seguridad para verlas aquí.';

  @override
  String get fastScroller => 'Desplazamiento rápido';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'Hace $years años',
      many: 'Hace $years años',
      one: 'Hace 1 año',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Todas las carpetas';

  @override
  String get newFolder => 'Nueva carpeta';

  @override
  String get folderName => 'Nombre de la carpeta';

  @override
  String get noSubfolders => 'Aquí no hay subcarpetas';

  @override
  String get folderEmpty => 'Esta carpeta está vacía';

  @override
  String get folderEmptyHint => 'Sube fotos con el botón de abajo.';

  @override
  String get sort => 'Ordenar';

  @override
  String get sortDate => 'Fecha';

  @override
  String get sortName => 'Nombre';

  @override
  String get sortSize => 'Tamaño';

  @override
  String get ascending => 'ascendente';

  @override
  String get descending => 'descendente';

  @override
  String get upload => 'Subir';

  @override
  String get uploadHere => 'Subir aquí';

  @override
  String get moveTo => 'Mover a...';

  @override
  String get copyTo => 'Copiar a...';

  @override
  String get moveHere => 'Mover aquí';

  @override
  String get copyHere => 'Copiar aquí';

  @override
  String get shareWithUser => 'Compartir con un usuario';

  @override
  String get searchUsers => 'Buscar usuarios';

  @override
  String get alreadySharedWith => 'Compartido con';

  @override
  String get stopSharing => 'Dejar de compartir';

  @override
  String get permRead => 'Solo lectura';

  @override
  String get permWrite => 'Puede editar';

  @override
  String sharedWith(String name) {
    return 'Compartido con $name';
  }

  @override
  String get createLink => 'Crear enlace público';

  @override
  String get manageLinks => 'Enlaces públicos';

  @override
  String get linkCreated => 'Enlace creado';

  @override
  String get allowDownload => 'Permitir descarga';

  @override
  String get linkExpires => 'Caduca';

  @override
  String get linkPasswordOptional => 'Contraseña (opcional)';

  @override
  String get passwordProtected => 'Protegido con contraseña';

  @override
  String get noLinks => 'No hay enlaces públicos para esta carpeta.';

  @override
  String get downloadZip => 'Descargar como ZIP';

  @override
  String get preparingZip => 'Preparando el archivo ZIP...';

  @override
  String get downloading => 'Descargando...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count elementos?',
      many: '¿Eliminar $count elementos?',
      one: '¿Eliminar 1 elemento?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return '¿Eliminar \"$name\"?';
  }

  @override
  String get deleteGoesToTrash =>
      'Los elementos se mueven a la papelera y se pueden restaurar.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos movidos a la papelera',
      many: '$count elementos movidos a la papelera',
      one: '1 elemento movido a la papelera',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos movidos',
      many: '$count elementos movidos',
      one: '1 elemento movido',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos copiados',
      many: '$count elementos copiados',
      one: '1 elemento copiado',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count con error';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos guardados en tu galería',
      many: '$count elementos guardados en tu galería',
      one: '1 elemento guardado en tu galería',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Guardar en el dispositivo';

  @override
  String get favorite => 'Favorito';

  @override
  String get showInFolder => 'Mostrar en la carpeta';

  @override
  String get editDate => 'Cambiar fecha';

  @override
  String get videoFailed =>
      'No se pudo preparar el vídeo para su reproducción.';

  @override
  String get videoWatch1080 => 'Ver en 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Preparando el vídeo... $percent%';
  }

  @override
  String get saveChanges => 'Guardar cambios';

  @override
  String get saveOverwrite => 'Reemplazar el original';

  @override
  String get saveOverwriteHint => 'El original va a la papelera.';

  @override
  String get saveCopy => 'Guardar como copia';

  @override
  String get saveCopyHint => 'Crea un archivo nuevo junto al original.';

  @override
  String get saving => 'Guardando...';

  @override
  String get discardChanges => '¿Descartar los cambios?';

  @override
  String get rotateLeft => 'Girar a la izquierda';

  @override
  String get rotateRight => 'Girar a la derecha';

  @override
  String get flipHorizontal => 'Voltear horizontalmente';

  @override
  String get flipVertical => 'Voltear verticalmente';

  @override
  String get toolRotate => 'Girar';

  @override
  String get toolCrop => 'Recortar';

  @override
  String get toolAdjust => 'Ajustar';

  @override
  String get cropFree => 'Libre';

  @override
  String get brightness => 'Brillo';

  @override
  String get contrast => 'Contraste';

  @override
  String get saturation => 'Saturación';

  @override
  String get mute => 'Silenciar';

  @override
  String trimLength(String duration) {
    return 'Duración $duration';
  }

  @override
  String get pickMedia => 'Elegir fotos y vídeos';

  @override
  String get allPhotos => 'Todas las fotos';

  @override
  String get noDeviceMedia => 'No hay fotos ni vídeos en este dispositivo';

  @override
  String uploadCount(int count) {
    return 'Subir ($count)';
  }

  @override
  String get uploading => 'Subiendo';

  @override
  String get uploadFinished => 'Subida terminada';

  @override
  String uploadingFile(int index, int total) {
    return 'Archivo $index de $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores',
      many: '$count errores',
      one: '1 error',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Hacer copia de seguridad de este dispositivo';

  @override
  String get backupNoAlbums => 'Elige los álbumes de los que hacer copia';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count álbumes seleccionados',
      many: '$count álbumes seleccionados',
      one: '1 álbum seleccionado',
      zero: 'Ningún álbum seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Álbumes para la copia de seguridad';

  @override
  String get chooseAlbumsHint =>
      'Las fotos y los vídeos de los álbumes seleccionados se suben a tu servidor.';

  @override
  String get backupTotal => 'En el dispositivo';

  @override
  String get backupDone => 'Con copia';

  @override
  String get backupRemaining => 'Pendientes';

  @override
  String get backupNow => 'Hacer copia ahora';

  @override
  String get backupIdle => 'Preparado';

  @override
  String get backupCancelled => 'Copia de seguridad cancelada';

  @override
  String get backupFinished => 'Todo tiene copia de seguridad';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores',
      many: '$count errores',
      one: '1 error',
    );
    return 'Terminado con $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Copia de seguridad detenida: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Ya hay una copia de seguridad en curso.';

  @override
  String get backupPhaseScanning => 'Escaneando el dispositivo...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Preparando archivos $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Comparando con el servidor...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Subiendo $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos fallaron',
      many: '$count archivos fallaron',
      one: '1 archivo falló',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Ajustes de la copia de seguridad';

  @override
  String get backupWifiOnly => 'Solo con Wi-Fi';

  @override
  String get backupChargingOnly => 'Solo mientras se carga';

  @override
  String get backupIncludeVideos => 'Incluir vídeos';

  @override
  String get backupBackground => 'Copia de seguridad en segundo plano';

  @override
  String get backupBackgroundHint =>
      'Se ejecuta periódicamente aunque la app esté cerrada. El sistema decide el momento exacto.';

  @override
  String get backupBatteryTitle =>
      'Android puede detener la copia de seguridad';

  @override
  String get backupBatteryText =>
      'Permite que PhotoRack use la batería sin restricciones para que la copia de seguridad siga con la pantalla apagada y en segundo plano.';

  @override
  String get backupBatterySamsung =>
      'Samsung: abre también Ajustes → Batería → Límites de uso en segundo plano y comprueba que PhotoRack no esté en Aplicaciones en suspensión ni en Aplicaciones en suspensión profunda.';

  @override
  String get backupBatteryAllow => 'Permitir';

  @override
  String get backupBatterySettings => 'Ajustes de la aplicación';

  @override
  String get deviceName => 'Nombre del dispositivo';

  @override
  String get backupTarget => 'Carpeta del servidor';

  @override
  String get backupFolderName => 'Nombre de la carpeta de copia de seguridad';

  @override
  String get constraintsNotMet =>
      'No se cumplen las condiciones de la copia de seguridad';

  @override
  String get notOnWifi => 'No estás conectado a una red Wi-Fi.';

  @override
  String get notCharging => 'El dispositivo no se está cargando.';

  @override
  String get runAnyway => 'Ejecutar igualmente';

  @override
  String get backupNotifTitle => 'Copia de seguridad de PhotoRack';

  @override
  String get backupNotifChannel => 'Progreso de la copia de seguridad';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Subidos $done de $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos con copia de seguridad',
      many: '$count archivos con copia de seguridad',
      one: '1 archivo con copia de seguridad',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count con copia, $errors con error';
  }

  @override
  String get backupNotifFailed =>
      'Copia de seguridad detenida. Se volverá a intentar más tarde.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Copia de seguridad detenida: $reason. Se volverá a intentar más tarde.';
  }

  @override
  String get favorites => 'Favoritos';

  @override
  String get favoritesEmpty => 'Aún no hay favoritos';

  @override
  String get favoritesEmptyHint =>
      'Toca el corazón en una foto o una carpeta para añadirla aquí.';

  @override
  String get searchFieldHint => 'Nombre de archivo, carpeta o cámara';

  @override
  String get searchHint => 'Busca por nombre o elige un filtro';

  @override
  String get searchNoResults => 'No se ha encontrado nada';

  @override
  String get typeImages => 'Fotos';

  @override
  String get typeVideos => 'Vídeos';

  @override
  String get typeAll => 'Todo';

  @override
  String get mediaTypeFilter => 'Tipo';

  @override
  String get includeSubfolders => 'Incluir subcarpetas';

  @override
  String get dateRange => 'Intervalo de fechas';

  @override
  String get memories => 'Recuerdos';

  @override
  String get memoriesEmpty => 'No hay recuerdos hoy';

  @override
  String get memoriesEmptyHint =>
      'Aquí aparecen las fotos tomadas tal día como hoy en años anteriores.';

  @override
  String get sharedWithMe => 'Compartido conmigo';

  @override
  String get sharedByMe => 'Compartido por mí';

  @override
  String get sharedEmpty => 'Aún no hay nada compartido';

  @override
  String get sharedEmptyHint =>
      'Aquí aparecen las carpetas que otras personas comparten contigo.';

  @override
  String get trash => 'Papelera';

  @override
  String get trashEmpty => 'La papelera está vacía';

  @override
  String get trashEmptyHint =>
      'Los elementos eliminados se quedan aquí hasta que se borran definitivamente.';

  @override
  String get restore => 'Restaurar';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos restaurados',
      many: '$count elementos restaurados',
      one: '1 elemento restaurado',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Eliminar definitivamente';

  @override
  String get emptyTrash => 'Vaciar papelera';

  @override
  String get emptyTrashConfirm =>
      '¿Eliminar definitivamente todo lo que hay en la papelera?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar definitivamente $count elementos?',
      many: '¿Eliminar definitivamente $count elementos?',
      one: '¿Eliminar definitivamente 1 elemento?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'No se puede deshacer.';

  @override
  String get settings => 'Ajustes';

  @override
  String get settingsServer => 'Servidor';

  @override
  String get settingsAccount => 'Cuenta';

  @override
  String get settingsLibrary => 'Biblioteca';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsStorage => 'Almacenamiento';

  @override
  String get changePassword => 'Cambiar contraseña';

  @override
  String get newPassword => 'Nueva contraseña';

  @override
  String get repeatPassword => 'Repite la nueva contraseña';

  @override
  String get passwordMin => 'Al menos 10 caracteres';

  @override
  String get passwordsDiffer => 'Las contraseñas no coinciden';

  @override
  String get passwordChanged =>
      'Contraseña cambiada. Se ha cerrado la sesión en los demás dispositivos.';

  @override
  String get twoFaOn => 'Activada';

  @override
  String get twoFaOff => 'Desactivada';

  @override
  String get twoFaEnable => 'Activar la autenticación de dos factores';

  @override
  String get twoFaDisable => 'Desactivar la autenticación de dos factores';

  @override
  String get twoFaDisabled => 'Autenticación de dos factores desactivada';

  @override
  String get regenerateRecovery => 'Generar nuevos códigos de recuperación';

  @override
  String get sessions => 'Sesiones activas';

  @override
  String get thisDevice => 'Este dispositivo';

  @override
  String get lastSeen => 'Última actividad';

  @override
  String get revoke => 'Cerrar esta sesión';

  @override
  String get visibilityFilter => 'Tipos de archivo visibles';

  @override
  String get visibilityHint =>
      'Los archivos ocultos se quedan en el servidor y nunca se eliminan. Simplemente no se muestran.';

  @override
  String visibilityCustom(int count) {
    return '$count extensiones visibles';
  }

  @override
  String get presetAll => 'Todos';

  @override
  String get presetOnlyJpeg => 'Solo JPEG';

  @override
  String get presetNoRaw => 'Sin RAW';

  @override
  String get catImages => 'Imágenes';

  @override
  String get catRaw => 'Fotos RAW';

  @override
  String get catVideos => 'Vídeos';

  @override
  String extCount(int visible, int total) {
    return '$visible de $total';
  }

  @override
  String get rawPairs => 'Fotos con archivo RAW';

  @override
  String get rawPairsHint =>
      'Cuando un archivo RAW y un JPEG, HEIC, PNG u otra imagen tienen el mismo nombre en la misma carpeta, mostrar:';

  @override
  String get rawPairsJpeg =>
      'La imagen (JPEG, HEIC, ...), con el RAW para descargar';

  @override
  String get rawPairsRaw => 'El archivo RAW';

  @override
  String get rawPairsBoth => 'Ambos archivos';

  @override
  String get defaultView => 'Pantalla de inicio';

  @override
  String get language => 'Idioma';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get clearCache => 'Borrar la caché de imágenes';

  @override
  String get cacheCleared => 'Caché borrada';

  @override
  String get resetBackupState =>
      'Restablecer el estado de la copia de seguridad';

  @override
  String get resetBackupStateHint =>
      'Olvida qué archivos tenían copia de seguridad. Los archivos que ya están en el servidor se vuelven a detectar; nada se sube dos veces.';

  @override
  String get errBadRequest => 'Solicitud no válida.';

  @override
  String get errUnauthorized =>
      'Tu sesión ha caducado o las credenciales son incorrectas.';

  @override
  String get errMfaRequired => 'Se necesita un código de dos factores.';

  @override
  String get errMfaEnrollment =>
      'Primero configura la autenticación de dos factores.';

  @override
  String get errConflict =>
      'Conflicto: ya existe un elemento con el mismo nombre o estado.';

  @override
  String get errTooLarge => 'El archivo es demasiado grande.';

  @override
  String get errInternal =>
      'Error del servidor. Vuelve a intentarlo más tarde.';

  @override
  String get errFacesDisabled =>
      'El reconocimiento facial no está activado en el servidor.';

  @override
  String get rightsTitle => 'Permisos';

  @override
  String get rightRead => 'Ver y descargar';

  @override
  String get rightCreate => 'Añadir archivos';

  @override
  String get rightEdit => 'Editar';

  @override
  String get rightMove => 'Mover y cambiar nombre';

  @override
  String get rightDelete => 'Eliminar';

  @override
  String get rightShare => 'Compartir con enlace';

  @override
  String get presetViewer => 'Lector';

  @override
  String get presetContributor => 'Colaborador';

  @override
  String get presetEditor => 'Editor';

  @override
  String get presetManager => 'Gestor';

  @override
  String get presetCustom => 'Personalizado';

  @override
  String get traverseOnlyTitle => 'Sin acceso a esta carpeta';

  @override
  String get traverseOnlyHint =>
      'Solo puedes entrar en las subcarpetas a las que tienes acceso.';

  @override
  String get noRightsHere => 'Aquí no tienes permiso para hacer esto.';

  @override
  String get shareFolderTitle => 'Compartir carpeta';

  @override
  String get shareWithUserTab => 'Usuario';

  @override
  String get shareWithGroupTab => 'Grupo';

  @override
  String get searchGroups => 'Buscar grupos';

  @override
  String get noGroups => 'No se han encontrado grupos';

  @override
  String viaGroup(String name) {
    return 'a través del grupo $name';
  }

  @override
  String get shareRightsUpdated => 'Permisos actualizados';

  @override
  String groupLabel(String name) {
    return 'Grupo: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'de $owner';
  }

  @override
  String get albums => 'Álbumes';

  @override
  String get albumsMine => 'Míos';

  @override
  String get albumsShared => 'Compartidos conmigo';

  @override
  String get albumsEmpty => 'Aún no hay álbumes';

  @override
  String get albumsEmptyHint =>
      'Crea un álbum y añade fotos de cualquier carpeta.';

  @override
  String get newAlbum => 'Nuevo álbum';

  @override
  String get albumName => 'Nombre del álbum';

  @override
  String get albumCreated => 'Álbum creado';

  @override
  String get albumEmpty => 'Este álbum está vacío';

  @override
  String get albumEmptyHint =>
      'Añade fotos desde la cronología o las carpetas.';

  @override
  String get addToAlbum => 'Añadir al álbum';

  @override
  String get chooseAlbum => 'Elige un álbum';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos añadidos al álbum',
      many: '$count elementos añadidos al álbum',
      one: '1 elemento añadido al álbum',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Quitar del álbum';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos quitados del álbum',
      many: '$count elementos quitados del álbum',
      one: '1 elemento quitado del álbum',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      '¿Quitar del álbum? Los archivos no se tocan.';

  @override
  String get renameAlbum => 'Cambiar nombre del álbum';

  @override
  String get deleteAlbum => 'Eliminar álbum';

  @override
  String deleteAlbumConfirm(String name) {
    return '¿Eliminar el álbum \"$name\"? Los archivos no se tocan.';
  }

  @override
  String get shareAlbum => 'Compartir álbum';

  @override
  String get albumPublicLink => 'Enlace público del álbum';

  @override
  String albumOwnerLabel(String name) {
    return 'Propietario: $name';
  }

  @override
  String get albumPermView => 'Solo ver';

  @override
  String get albumPermWrite => 'Puede añadir y quitar';

  @override
  String get inAlbums => 'En álbumes';

  @override
  String get albumDownload => 'Descargar álbum como ZIP';

  @override
  String get setAsCover => 'Usar como portada';

  @override
  String get coverSet => 'Portada actualizada';

  @override
  String get people => 'Personas';

  @override
  String get peopleEmpty => 'Aún no se ha reconocido a nadie';

  @override
  String get peopleEmptyHint =>
      'Las caras se agrupan automáticamente cuando se han procesado las fotos.';

  @override
  String get personUnnamed => 'Sin nombre';

  @override
  String get personSimilarTitle => 'Quizá la misma persona';

  @override
  String get personSimilarMerge => 'Unir';

  @override
  String get personSimilarNot => 'No es';

  @override
  String get peopleShowUnnamed => 'Mostrar sin nombre';

  @override
  String get peopleNoNamed => 'Aún no hay personas con nombre';

  @override
  String get peopleNoNamedHint =>
      'Pon nombre a las personas para verlas aquí. Las demás también se han encontrado: muéstralas con Mostrar sin nombre.';

  @override
  String get personSortNewest => 'Más recientes primero';

  @override
  String get personSortOldest => 'Más antiguas primero';

  @override
  String get personSortAlbum => 'Por álbum';

  @override
  String get personSortFolder => 'Por carpeta';

  @override
  String get personNoAlbum => 'Sin álbum';

  @override
  String get personNoFolder => 'Solo mediante álbumes compartidos';

  @override
  String get personGroupOrder => 'Orden de los grupos';

  @override
  String get personGroupName => 'Por nombre';

  @override
  String get personGroupCount => 'Más fotos primero';

  @override
  String get renamePerson => 'Poner nombre';

  @override
  String get personName => 'Nombre';

  @override
  String get mergePerson => 'Combinar con...';

  @override
  String get mergeChoose => 'Elige una persona para combinar';

  @override
  String get peopleActionsHint =>
      'Toca una persona para ver sus fotos. Mantén pulsado para ponerle nombre, combinarla u ocultarla.';

  @override
  String get mergeDone => 'Personas combinadas';

  @override
  String mergeConfirm(String source, String target) {
    return '¿Combinar \"$source\" con \"$target\"?';
  }

  @override
  String get hidePerson => 'Ocultar a esta persona';

  @override
  String get unhidePerson => 'Mostrar a esta persona';

  @override
  String get showHiddenPeople => 'Mostrar ocultas';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caras',
      many: '$count caras',
      one: '1 cara',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Caras en esta foto';

  @override
  String get assignFace => 'Cambiar persona';

  @override
  String get assignFaceNew => 'Nueva persona...';

  @override
  String get unassignFace => 'Quitar de la persona';

  @override
  String get faceUpdated => 'Cara actualizada';

  @override
  String get noFaces => 'No se han detectado caras';

  @override
  String get choosePerson => 'Elige una persona';

  @override
  String get places => 'Lugares';

  @override
  String get map => 'Mapa';

  @override
  String get mapEmpty => 'No hay fotos con coordenadas GPS';

  @override
  String get placesEmpty => 'Aún no hay lugares';

  @override
  String get placesEmptyHint =>
      'Los lugares se obtienen de las coordenadas GPS de tus fotos.';

  @override
  String get geonamesAttribution => 'Nombres de lugares: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© colaboradores de OpenStreetMap';

  @override
  String get openPlaces => 'Explorar por lugar';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      many: '$count fotos',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ciudades',
      many: '$count ciudades',
      one: '1 ciudad',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Lugar';

  @override
  String get previous => 'Anterior';

  @override
  String get next => 'Siguiente';

  @override
  String get zoomIn => 'Acercar';

  @override
  String get zoomOut => 'Alejar';

  @override
  String get zoomFit => 'Ajustar a la pantalla';

  @override
  String get slideshowPlay => 'Iniciar presentación';

  @override
  String get slideshowPause => 'Pausar presentación';

  @override
  String get slideshowInterval => 'Intervalo de la presentación';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Tira de miniaturas';

  @override
  String get rotated => 'Foto girada';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Cerrar';

  @override
  String get copiedTo => 'Copiado';

  @override
  String get downloadOriginal => 'Descargar original';

  @override
  String get renamedOk => 'Nombre cambiado';

  @override
  String get dateChanged => 'Fecha cambiada';

  @override
  String get viewerHelp =>
      'Flechas: navegar. Espacio: presentación o pausa. Esc: cerrar.';

  @override
  String get zoomYears => 'Años';

  @override
  String get zoomMonths => 'Meses';

  @override
  String get zoomDays => 'Días';

  @override
  String get timelineZoom => 'Zoom de la cronología';

  @override
  String get updateAvailable => 'Hay una nueva versión disponible';

  @override
  String updateBody(String version, String current) {
    return 'La versión $version está lista para instalarse (instalada: $current).';
  }

  @override
  String get updateDownload => 'Descargar e instalar';

  @override
  String get updateLater => 'Más tarde';

  @override
  String get checkUpdates => 'Buscar actualizaciones';

  @override
  String get upToDate => 'Tienes la versión más reciente';

  @override
  String get updateDownloading => 'Descargando la actualización...';

  @override
  String get updateVerifyFailed =>
      'La suma de comprobación no coincide. Se ha rechazado la actualización.';

  @override
  String updateInstallFailed(String reason) {
    return 'No se pudo iniciar el instalador: $reason';
  }

  @override
  String get updateIosLink => 'Abrir el enlace de iOS';

  @override
  String get updateUnavailable => 'El servidor no tiene ninguna app publicada.';

  @override
  String get appVersionLabel => 'Versión de la app';

  @override
  String get updatePermission =>
      'Permite las instalaciones desde esta fuente y vuelve a intentarlo.';

  @override
  String moreCount(int count) {
    return '$count más';
  }

  @override
  String get selectionNoRights => 'Algunos elementos no permiten esta acción.';

  @override
  String get reorderKeyboardHint => 'Usa las teclas de flecha para navegar.';

  @override
  String get scopeLibrary => 'Toda la biblioteca';

  @override
  String get allUsers => 'Todos los usuarios';

  @override
  String get allUsersHint => 'Los espacios personales de todos';

  @override
  String get privateSpaceBanner =>
      'Estás viendo el espacio personal de otro usuario. Este acceso queda registrado en el registro de auditoría.';

  @override
  String get settingsPrivacy => 'Privacidad';

  @override
  String get fullAccessInactiveTitle => 'El acceso total está inactivo';

  @override
  String get fullAccessInactiveHint =>
      'Tu cuenta tiene acceso total, pero solo funciona mientras la autenticación de dos factores (2FA) esté activada. Activa la 2FA para habilitarlo.';

  @override
  String get fullAccessYouHave => 'Tienes acceso total';

  @override
  String get fullAccessYouHaveHint =>
      'Puedes ver y cambiar los espacios personales de todos los usuarios. Cada vez que entras en ellos queda en el registro de auditoría.';

  @override
  String get privacyWhoCanSee =>
      'Quién puede ver todos los espacios personales';

  @override
  String get privacyWhoCanSeeHint =>
      'Estas cuentas tienen acceso total a la biblioteca, incluidos los espacios personales de todos los usuarios.';

  @override
  String get privacyNobody => 'No hay cuentas así';

  @override
  String get privacyActive => 'activo';

  @override
  String get privacyDormant => 'inactivo (sin 2FA)';

  @override
  String get backupVaultBlocked =>
      'La copia de seguridad está en pausa: la carpeta de copia está dentro de una carpeta bloqueada (bóveda). Elige otra carpeta de copia de seguridad.';

  @override
  String get biometricDisabled => 'Desbloqueo con huella/cara desactivado';

  @override
  String get biometricEnableBody =>
      'Desbloquea esta carpeta con tu huella o tu cara en este dispositivo en lugar de escribir la contraseña. La clave se guarda en el hardware seguro de este dispositivo y solo se libera tras la autenticación biométrica.';

  @override
  String get biometricEnableFailed =>
      'No se pudo activar el desbloqueo biométrico';

  @override
  String get biometricEnableTitle =>
      '¿Activar el desbloqueo con huella/cara en este dispositivo?';

  @override
  String get biometricEnabled => 'Desbloqueo con huella/cara activado';

  @override
  String get biometricEnabledOnDevice => 'Activado en este dispositivo';

  @override
  String get biometricFailed =>
      'Ha fallado el desbloqueo biométrico. Usa la contraseña.';

  @override
  String get biometricInvalidated =>
      'Tus datos biométricos han cambiado, así que la clave guardada se ha invalidado. Desbloquea con la contraseña; después podrás volver a activar el desbloqueo biométrico.';

  @override
  String get biometricLockedOut =>
      'Demasiados intentos fallidos. Usa la contraseña.';

  @override
  String get biometricOffHint =>
      'Desbloquear con huella o cara en este dispositivo';

  @override
  String biometricPromptTitle(String name) {
    return 'Desbloquear $name';
  }

  @override
  String get biometricRevoked =>
      'Este dispositivo se ha quitado de la carpeta en el servidor. Desbloquea con la contraseña.';

  @override
  String get biometricUnlock => 'Desbloqueo con huella / cara';

  @override
  String get compactLayout => 'Diseño compacto';

  @override
  String get compactLayoutHint =>
      'Espacios más pequeños y listas y barras más densas';

  @override
  String confirmDeleteSelection(String summary) {
    return '¿Mover $summary a la papelera?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $count días',
      many: 'Hace $count días',
      one: 'Hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $count horas',
      many: 'Hace $count horas',
      one: 'Hace 1 hora',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $count minutos',
      many: 'Hace $count minutos',
      one: 'Hace 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Ahora mismo';

  @override
  String get deletePermanently => 'Eliminar definitivamente';

  @override
  String get dontAskAgain => 'No volver a preguntar';

  @override
  String get enable => 'Activar';

  @override
  String get notNow => 'Ahora no';

  @override
  String get encryptNow => 'Cifrar ahora';

  @override
  String get errUseVaultApi =>
      'Esta carpeta es una carpeta bloqueada; ábrela desde la lista de carpetas.';

  @override
  String get errVaultBadSecret =>
      'Contraseña o clave de recuperación incorrecta.';

  @override
  String get errVaultBusy =>
      'La carpeta se está cifrando o descifrando. Vuelve a intentarlo cuando termine.';

  @override
  String get errVaultLocked =>
      'La carpeta está bloqueada. Desbloquéala primero.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders y $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas',
      many: '$count carpetas',
      one: '1 carpeta',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      many: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Importar ($count)';
  }

  @override
  String get lastUsed => 'Último uso';

  @override
  String get leavesVaultTitle => 'Esto sale de la carpeta bloqueada';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count fotos descifradas se escribirán fuera de la carpeta bloqueada y dejarán de estar protegidas por ella.',
      many:
          '$count fotos descifradas se escribirán fuera de la carpeta bloqueada y dejarán de estar protegidas por ella.',
      one: 'La foto descifrada se escribirá fuera de la carpeta bloqueada y dejará de estar protegida por ella.',
    );
    return '$_temp0';
  }

  @override
  String get lockBgImmediately => 'Inmediatamente';

  @override
  String get lockBgOneMinute => 'Tras 1 minuto';

  @override
  String get lockBgServer => 'Según el tiempo de espera del servidor';

  @override
  String get lockOnBackground => 'Bloquear cuando la app pase a segundo plano';

  @override
  String get lockThisFolder => 'Bloquear esta carpeta';

  @override
  String lockFolderTitle(String name) {
    return 'Bloquear \"$name\"';
  }

  @override
  String get lockFolderIntro =>
      'La carpeta se convierte en una bóveda: su contenido se cifra en el servidor y solo tú puedes abrirla.';

  @override
  String get lockConseq1 =>
      'Sus fotos desaparecen de la cronología, la búsqueda, el mapa, los lugares, las personas, los recuerdos y los favoritos.';

  @override
  String get lockConseq2 =>
      'No se puede compartir, enlazar ni añadir a álbumes. Primero hay que quitar los elementos compartidos y los enlaces existentes.';

  @override
  String get lockConseq3 =>
      'Los administradores y los usuarios con acceso total no pueden abrirla.';

  @override
  String get lockConseq4 =>
      'Si pierdes tanto la contraseña como la clave de recuperación, el contenido no se podrá recuperar.';

  @override
  String get lockConseq5 =>
      'El contenido existente se cifra en segundo plano; la carpeta es de solo lectura hasta que termine.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      many: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'Las contraseñas no coinciden';

  @override
  String get recoveryKey => 'Clave de recuperación';

  @override
  String get recoveryKeyExplain =>
      'Esta clave de recuperación desbloquea la carpeta si olvidas la contraseña. Solo se muestra una vez. Guárdala en un lugar seguro, fuera de este teléfono.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Clave de recuperación de PhotoRack para \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'He guardado la clave de recuperación';

  @override
  String get recoveryKeyTitle => 'Clave de recuperación';

  @override
  String get required => 'Obligatorio';

  @override
  String get revokeAccess => 'Revocar';

  @override
  String get revokeOthersAction => 'Cerrar todas las demás sesiones';

  @override
  String get revokeOthersBody =>
      'Todos los demás dispositivos y navegadores con sesión iniciada en tu cuenta tendrán que volver a iniciar sesión.';

  @override
  String get revokeOthersTitle => '¿Cerrar todas las demás sesiones?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones cerradas',
      many: '$count sesiones cerradas',
      one: '1 sesión cerrada',
      zero: 'No había otras sesiones activas',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Ejecutar en segundo plano';

  @override
  String get saveFile => 'Guardar archivo';

  @override
  String get sessionApiClient => 'Cliente de API';

  @override
  String get sessionApp => 'App PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'App PhotoRack en $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser en $os';
  }

  @override
  String get sessionWeb => 'Navegador web';

  @override
  String get strengthEmpty => 'Introduce una contraseña';

  @override
  String get strengthWeak => 'Débil';

  @override
  String get strengthFair => 'Aceptable';

  @override
  String get strengthGood => 'Buena';

  @override
  String get strengthStrong => 'Fuerte';

  @override
  String get unlock => 'Desbloquear';

  @override
  String unlockTitle(String name) {
    return 'Desbloquear \"$name\"';
  }

  @override
  String get unlockWithBiometrics => 'Usar huella / cara';

  @override
  String get usePassword => 'Usar contraseña';

  @override
  String get useRecoveryKey => 'Usar clave de recuperación';

  @override
  String get vaultAutoLock => 'Bloqueo automático';

  @override
  String get vaultAutoLockHint => 'Se bloquea tras este tiempo de inactividad';

  @override
  String vaultAutoLockIn(String time) {
    return 'Bloqueo automático en $time';
  }

  @override
  String get vaultChangePassword => 'Cambiar contraseña';

  @override
  String get vaultCreating => 'Bloqueando la carpeta...';

  @override
  String get vaultCurrentPassword => 'Contraseña actual';

  @override
  String get vaultDecryptAction => 'Descifrar';

  @override
  String get vaultDecryptBody =>
      'Todo el contenido se descifra y la carpeta vuelve a ser una carpeta normal. Volverá a ser visible para las personas con las que está compartida y para la indexación.';

  @override
  String get vaultDecryptHint => 'Volver a convertirla en una carpeta normal';

  @override
  String get vaultDecryptTitle =>
      'Descifrar y desbloquear la carpeta definitivamente';

  @override
  String get vaultDecrypted => 'La carpeta vuelve a ser una carpeta normal';

  @override
  String get vaultDecrypting => 'Descifrando...';

  @override
  String get vaultDeleteConfirmBody =>
      'Los elementos eliminados de una carpeta bloqueada NO se mueven a la papelera. No se puede deshacer.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return '¿Eliminar definitivamente $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '\"$name\" y TODO su contenido se destruirán. No hay papelera ni vuelta atrás.';
  }

  @override
  String get vaultDeleteFinalTitle =>
      '¿Eliminar la carpeta bloqueada para siempre?';

  @override
  String get vaultDeleteHint => 'Destruye la carpeta y todo lo que contiene';

  @override
  String get vaultDeleteNameMismatch => 'El nombre no coincide';

  @override
  String get vaultDeleteTitle => 'Eliminar definitivamente';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Escribe \"$name\" para confirmar';
  }

  @override
  String vaultDeleted(String summary) {
    return 'Eliminado definitivamente: $summary';
  }

  @override
  String get vaultDeletedForever => 'Se ha eliminado la carpeta bloqueada';

  @override
  String get vaultDevices => 'Dispositivos con desbloqueo biométrico';

  @override
  String get vaultEmpty => 'Esta carpeta bloqueada está vacía';

  @override
  String get vaultEmptyHint => 'Sube fotos o impórtalas desde tu biblioteca.';

  @override
  String get vaultEncrypting => 'Cifrando...';

  @override
  String vaultExportBody(String summary, String dest) {
    return 'Se descifrará $summary en $dest. Dejará de estar protegido.';
  }

  @override
  String get vaultExportCopy => 'Copiar fuera';

  @override
  String get vaultExportHere => 'Exportar aquí';

  @override
  String get vaultExportMove => 'Mover fuera';

  @override
  String get vaultExportOut => 'Exportar a la biblioteca...';

  @override
  String get vaultExportTo => 'Exportar a una carpeta';

  @override
  String get vaultExportToDevice => 'Guardar en la galería del dispositivo';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos exportados',
      many: '$count elementos exportados',
      one: '1 elemento exportado',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Exportando...';

  @override
  String get vaultImportCopy => 'Copiar (conservar el original)';

  @override
  String get vaultImportCopyHint =>
      'El original sin cifrar se queda en la biblioteca';

  @override
  String get vaultImportFromLibrary => 'Importar desde la biblioteca';

  @override
  String get vaultImportMove => 'Mover (recomendado)';

  @override
  String get vaultImportMoveHint => 'El original se quita de la biblioteca';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importar $count elementos',
      many: 'Importar $count elementos',
      one: 'Importar 1 elemento',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos importados',
      many: '$count elementos importados',
      one: '1 elemento importado',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Importando...';

  @override
  String get vaultJobFailed => 'La operación ha fallado';

  @override
  String get vaultLockFolderAction => 'Bloquear carpeta';

  @override
  String get vaultLockNow => 'Bloquear ahora';

  @override
  String get vaultLocked => 'Bloqueada';

  @override
  String get vaultUnlocked => 'Desbloqueada';

  @override
  String get vaultNewPassword => 'Nueva contraseña';

  @override
  String get vaultNoDevices => 'No hay dispositivos registrados';

  @override
  String get vaultOwnerOnly =>
      'Solo el propietario puede abrir esta carpeta bloqueada';

  @override
  String get vaultPassword => 'Contraseña';

  @override
  String get vaultPasswordChanged => 'Contraseña cambiada';

  @override
  String get vaultPasswordConfirm => 'Confirmar contraseña';

  @override
  String vaultPasswordHint(int min) {
    return 'Elige una contraseña segura de al menos $min caracteres. La necesitarás para abrir la carpeta.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se han encontrado $count archivos sin cifrar en esta carpeta',
      many: 'Se han encontrado $count archivos sin cifrar en esta carpeta',
      one: 'Se ha encontrado 1 archivo sin cifrar en esta carpeta',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'La carpeta es de solo lectura hasta que esto termine.';

  @override
  String get vaultRevokeDeviceBody =>
      'Este dispositivo ya no podrá desbloquear la carpeta con biometría.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return '¿Revocar \"$name\"?';
  }

  @override
  String get vaultRootName => 'Carpeta bloqueada';

  @override
  String get vaultRotateKey => 'Renovar la clave de recuperación';

  @override
  String get vaultRotateKeyAction => 'Crear nueva clave';

  @override
  String get vaultRotateKeyHint =>
      'La clave de recuperación anterior deja de funcionar';

  @override
  String get vaultSetPassword => 'Establece una contraseña';

  @override
  String get vaultSettings => 'Ajustes de la carpeta bloqueada';

  @override
  String get errInsufficientStorage =>
      'El servidor se ha quedado sin espacio de almacenamiento. Libera espacio en el servidor y vuelve a intentarlo.';

  @override
  String get errVaultCorrupt =>
      'Esta carpeta está dañada y no se puede leer. Ponte en contacto con el administrador.';

  @override
  String get vaultPasswordNeededTitle =>
      'Introduce la contraseña de la carpeta para continuar';

  @override
  String get mapTruncated =>
      'Solo se muestran los 50.000 lugares más recientes';

  @override
  String get addToFavorites => 'Añadir a favoritos';

  @override
  String get removeFromFavorites => 'Quitar de favoritos';

  @override
  String get favoritesFolders => 'Carpetas';

  @override
  String get favoritesCardHint => 'Fotos, vídeos y carpetas que has marcado';

  @override
  String get linkedFolders => 'Carpetas vinculadas';

  @override
  String get folderMissing => 'No disponible';

  @override
  String get folderMissingHint => 'Esta carpeta ya no existe.';

  @override
  String get removeLink => 'Quitar vínculo';

  @override
  String get removeLinkConfirm =>
      'La carpeta se queda donde está; solo se quita su vínculo con este álbum. Las fotos añadidas individualmente se quedan en el álbum.';

  @override
  String get linkRemoved => 'Vínculo quitado';

  @override
  String get albumFolderModeTitle => 'Cómo añadir las carpetas';

  @override
  String get albumFolderLink =>
      'Vincular la carpeta (las fotos nuevas aparecen automáticamente)';

  @override
  String get albumFolderSnapshot => 'Solo las fotos actuales';

  @override
  String get albumIncludeSubfolders => 'Incluir subcarpetas';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas vinculadas al álbum',
      many: '$count carpetas vinculadas al álbum',
      one: '1 carpeta vinculada al álbum',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Añadido a favoritos';

  @override
  String get favoritesRemovedFolders => 'Quitado de favoritos';

  @override
  String get favoritesFoldersEmptyHint =>
      'Toca el corazón en una foto o una carpeta para añadirla aquí.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Este servidor ejecuta PhotoRack $version, anterior a la $min que necesita esta app. Puede que algunas funciones no vayan. Pide al administrador que actualice el servidor.';
  }

  @override
  String get serverApiNewerWarning =>
      'Este servidor usa una API más reciente de la que entiende esta app. Actualiza la app.';

  @override
  String get storageUnavailableWarning =>
      'El servidor no puede acceder a la biblioteca de fotos en este momento. Puede que la navegación falle y no se puede cambiar nada hasta que un administrador lo solucione.';

  @override
  String get serverBuildLabel => 'Compilación del servidor';

  @override
  String get folderCoverMenu => 'Usar como portada de carpeta';

  @override
  String get folderCoverTitle => 'Usar como portada de carpeta';

  @override
  String get folderCoverHint =>
      'Elige la carpeta que debe representar esta foto. Puede usarla cualquier carpeta de su rama, hasta lo más alto del espacio.';

  @override
  String get folderCoverCurrent => 'actual';

  @override
  String get folderCoverNone =>
      'No puedes cambiar la portada de ninguna carpeta de esta rama.';

  @override
  String folderCoverSet(String name) {
    return 'Esta foto es ahora la portada de \"$name\"';
  }

  @override
  String get folderCoverReset => 'Usar portada automática';

  @override
  String folderCoverResetDone(String name) {
    return '\"$name\" vuelve a usar su portada automática';
  }

  @override
  String get findAlbum => 'Buscar un álbum';

  @override
  String get backupCameraHint =>
      'Fotos y vídeos hechos con la cámara (recomendado)';

  @override
  String get backupAllPhotosHint =>
      'Todo lo del teléfono: también capturas de pantalla, imágenes de Viber, WhatsApp y otras apps, y descargas';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Subidas: $uploaded · Ya en el servidor: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return '¿Subir $count archivos?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send fotos y vídeos de este teléfono no están en el servidor y se subirán. Otros $placed ya están en el servidor; solo se colocarán en la carpeta de copias, sin subirlos.\n\nSi ya copiaste estas fotos al servidor de otra forma, cancela y comprueba que la copia está en la biblioteca.';
  }

  @override
  String get backupLargeGo => 'Subir';

  @override
  String get backupTargetPick => 'Carpeta de copias';

  @override
  String get backupTargetHere => 'Copiar aquí';

  @override
  String get backupTargetPersonalOnly =>
      'Elige una carpeta de tu espacio personal';

  @override
  String get backupLayout => 'Subcarpetas';

  @override
  String get backupLayoutYearMonth => 'Año y mes (2024/05)';

  @override
  String get backupLayoutYear => 'Año (2024)';

  @override
  String get backupLayoutNone => 'Ninguna, todo en una carpeta';

  @override
  String get backupLayoutHint =>
      'Se aplica a las nuevas subidas; los archivos ya copiados se quedan donde están.';

  @override
  String get viewerShowTools => 'Mostrar herramientas';

  @override
  String get viewerOpenRaw => 'Abrir el archivo RAW';

  @override
  String get viewerBackFromRaw => 'Volver a la foto';

  @override
  String get viewerHideTools => 'Ocultar herramientas';

  @override
  String get accountsTitle => 'Servidores y cuentas';

  @override
  String get accountAdd => 'Añadir un servidor o una cuenta';

  @override
  String get accountSignedOut => 'Sesión cerrada: toca para iniciar sesión';

  @override
  String get accountBackupHere => 'La copia de seguridad del teléfono va aquí';

  @override
  String get accountRemove => 'Quitar de este teléfono';

  @override
  String accountRemoveConfirm(String name, String url) {
    return '¿Quitar $name ($url) de este teléfono? Se cerrará la sesión y se olvidará el registro de lo que este teléfono copió allí. No se borra nada en el servidor.';
  }

  @override
  String get accountSignInThere => 'Iniciar sesión allí';

  @override
  String get changeAddress => 'Cambiar dirección';

  @override
  String get changeAddressHint =>
      'La nueva dirección de este servidor, por ejemplo tras un cambio de dominio. La sesión, la copia de seguridad y los ajustes se mantienen.';

  @override
  String get addressChanged => 'Dirección cambiada';

  @override
  String get addressUnreachable =>
      'Ningún servidor PhotoRack responde en esta dirección.';

  @override
  String get addressOtherServer =>
      'Esta dirección lleva a otro servidor PhotoRack. Puedes añadirlo como otra cuenta.';

  @override
  String get addressCannotVerify =>
      'No se puede comprobar que sea el mismo servidor (requiere PhotoRack 1.6.0 o posterior y la dirección antigua debe seguir respondiendo). En su lugar, puedes iniciar sesión en la nueva dirección.';

  @override
  String get backupServer => 'Copia de seguridad en';

  @override
  String get backupServerPick =>
      '¿Qué servidor recibe la copia de seguridad del teléfono?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Se configura en $name: cambia a esa cuenta para modificarlo';
  }

  @override
  String get personUsePhoto => 'Usar como su foto';

  @override
  String get personPhotoSet => 'Foto establecida';

  @override
  String get peopleMergeChoose =>
      'Elige la persona que quieres conservar. Las demás se combinarán con ella.';

  @override
  String get peopleMergeInto => 'Combinar con otra persona';

  @override
  String get peopleMergeSelected => 'Combinar seleccionadas';

  @override
  String get peopleSelect => 'Seleccionar';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by llama a esta persona $name';
  }

  @override
  String get personNameUse => 'Usar el nombre';

  @override
  String get inboxTitle => 'Notificaciones';

  @override
  String get inboxEmpty => 'No hay notificaciones.';

  @override
  String get inboxMarkAll => 'Marcar todas como leídas';

  @override
  String get inboxClear => 'Borrar';

  @override
  String inboxShare(String by, String name) {
    return '$by compartió contigo la carpeta $name';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by compartió contigo el álbum $name';
  }

  @override
  String get inboxNewPeople => 'Se encontraron personas nuevas en tus fotos';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by añadió fotos a $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Se abrió tu enlace $name';
  }

  @override
  String get twoStepChoose => '¿Cómo quiere recibir los códigos?';

  @override
  String get twoStepApp => 'App de autenticación';

  @override
  String get twoStepAppHint =>
      'Un código de una app como Aegis o Google Authenticator. Lo más seguro; necesario para el acceso completo.';

  @override
  String get twoStepEmail => 'Correo electrónico';

  @override
  String get twoStepEmailHint =>
      'Se le envía un código por correo en cada inicio de sesión.';

  @override
  String get twoStepEmailIntro =>
      'En cada inicio de sesión se enviará un código de 6 dígitos a esta dirección.';

  @override
  String get twoStepAddress => 'Dirección de correo';

  @override
  String get twoStepSendCode => 'Enviar un código';

  @override
  String twoStepSent(String addr) {
    return 'Hemos enviado un código a $addr.';
  }

  @override
  String get twoStepSendAgain => 'Enviar de nuevo';

  @override
  String twoStepLoginHint(String addr) {
    return 'Hemos enviado un código de 6 dígitos a $addr. Escríbalo aquí, o un código de recuperación.';
  }

  @override
  String get twoStepMailWait =>
      'Se envió un código hace un momento: revise su correo (y la carpeta de spam).';

  @override
  String get twoStepMailFailed =>
      'No se pudo enviar el código por correo. Inténtelo de nuevo en un momento o use un código de recuperación.';

  @override
  String twoStepOnEmail(String addr) {
    return 'La verificación en dos pasos está activada: los códigos se envían a $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'El acceso completo requiere la app de autenticación: los códigos por correo no bastan. Desactive la verificación en dos pasos y vuelva a activarla con la app.';

  @override
  String get vaultLockOnLeave => 'Al salir (pregunta cada vez)';

  @override
  String get vaultLocksOnLeave => 'Se bloquea al salir';

  @override
  String get vaultPinTitle => 'PIN o patrón';

  @override
  String get vaultPinOffHint =>
      'Abre esta carpeta bloqueada con su propio PIN o patrón en este dispositivo';

  @override
  String get vaultPinOnPin => 'Activado: PIN en este dispositivo';

  @override
  String get vaultPinOnPattern => 'Activado: patrón en este dispositivo';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Patrón';

  @override
  String get vaultPinEnter => 'Introduce un PIN (al menos 4 dígitos)';

  @override
  String get vaultPinRepeat => 'Introduce el PIN de nuevo';

  @override
  String get vaultPatternDraw => 'Dibuja un patrón (al menos 4 puntos)';

  @override
  String get vaultPatternRepeat => 'Dibuja el patrón de nuevo';

  @override
  String get vaultPinMismatch => 'No coinciden. Inténtalo de nuevo.';

  @override
  String get vaultPatternTooShort => 'Une al menos 4 puntos.';

  @override
  String get vaultPinSetupHint =>
      'Solo para esta carpeta bloqueada en este dispositivo. Tras 5 intentos fallidos se elimina y hace falta la contraseña.';

  @override
  String get vaultPinEnabled => 'Desbloqueo con PIN activado';

  @override
  String get vaultPinDisabled => 'Desbloqueo con PIN desactivado';

  @override
  String vaultPinWrong(int n) {
    return 'Incorrecto. Intentos restantes: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Demasiados intentos fallidos: desbloquea con la contraseña y vuelve a configurar el PIN.';

  @override
  String get vaultUsePin => 'Usar PIN';

  @override
  String get vaultUsePattern => 'Usar patrón';

  @override
  String get vaultPinUnlockHint => 'Introduce el PIN';

  @override
  String get vaultPatternUnlockHint => 'Dibuja el patrón';

  @override
  String get castToTv => 'Enviar a la TV';

  @override
  String get castChooseTv => 'Elige una TV';

  @override
  String get castSearching => 'Buscando televisores…';

  @override
  String get castNoneFound =>
      'Aún no se ha encontrado ninguna TV. Comprueba que esté encendida, en la misma red Wi-Fi que el teléfono y que no haya ninguna VPN activa.';

  @override
  String get castUnavailable =>
      'No se pudo iniciar la transmisión. Comprueba que los Servicios de Google Play estén instalados y actualizados.';

  @override
  String castShowingOn(String name) {
    return 'Mostrando en $name';
  }

  @override
  String get castStop => 'Dejar de enviar';

  @override
  String get castPreparing => 'Preparando el vídeo para la TV…';

  @override
  String get castUnsupported => 'Este archivo no se puede mostrar en la TV';

  @override
  String get castFailed => 'No se pudo enviar a la TV';

  @override
  String get castConnectFailed => 'No se pudo conectar con la TV';

  @override
  String get castPlay => 'Reproducir';

  @override
  String get castPause => 'Pausa';

  @override
  String get castBack10 => 'Retroceder 10 segundos';

  @override
  String get castForward10 => 'Avanzar 10 segundos';

  @override
  String inboxBackupFailed(String name) {
    return 'La copia de seguridad $name ha fallado';
  }

  @override
  String get themeColors => 'Colores';

  @override
  String get themeHint =>
      'Los colores pertenecen a tu cuenta: son los mismos en todos los navegadores y en la aplicación. El resto se ajusta a ellos para que todo se lea bien. La vista de una foto sigue siendo oscura.';

  @override
  String get loginPicMenu => 'Usar en la página de acceso';

  @override
  String get loginPicConfirm =>
      'Cualquiera que abra la página de acceso verá esta foto, incluso sin cuenta.';

  @override
  String get loginPicSet => 'La imagen está en la página de acceso';

  @override
  String get themeOwnAccent => 'Color principal propio';

  @override
  String get themeOwnBgLight => 'Fondo en modo claro';

  @override
  String get themeOwnBgDark => 'Fondo en modo oscuro';

  @override
  String get themeNameGreen => 'Verde';

  @override
  String get themeNameOcean => 'Océano';

  @override
  String get themeNameViolet => 'Violeta';

  @override
  String get themeNameRose => 'Rosa';

  @override
  String get themeNameTerracotta => 'Terracota';

  @override
  String get themeNameGold => 'Oro';

  @override
  String get themeNameGraphite => 'Grafito';

  @override
  String get colorHue => 'Tono';

  @override
  String get colorSaturation => 'Saturación';

  @override
  String get colorLightness => 'Luminosidad';

  @override
  String get shareSaveIn => 'Las fotos nuevas se guardan en';

  @override
  String get shareSaveHere => 'Guardar aquí';

  @override
  String get shareSaveHint =>
      'Lo que ya está en el servidor no se vuelve a subir.';

  @override
  String get shareNoAlbum => 'Solo guardar, sin álbum';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos están en el servidor',
      one: '1 elemento está en el servidor',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos ya estaban en el álbum',
      one: '1 elemento ya estaba en el álbum',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se añadieron $count elementos',
      one: 'No se añadió 1 elemento',
    );
    return '$_temp0: ya están en el álbum o su propietario no puede ver la carpeta donde se guardan.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Este álbum es de $name. Solo muestra fotos que $name puede ver, así que guárdalas en una carpeta a la que ambos tengáis acceso.';
  }

  @override
  String get sharePickFolder => 'Elegir carpeta';

  @override
  String get shareOpenAlbum => 'Abrir álbum';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Restaurando la ubicación de las fotos $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Fotos del servidor con la ubicación restaurada: $count';
  }
}
