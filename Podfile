platform :ios, '17.0'

target 'PolliStream' do
  # Enlace estático: un solo binario, sin frameworks incrustados que haya que
  # re-firmar al instalar con Sideloadly y un Apple ID gratuito.
  use_frameworks! :linkage => :static

  # MPEG-TS (.ts), MKV, AVI, WebM y FLV dentro de la app. AVPlayer se intenta
  # primero; VLCKit entra como respaldo o para los contenedores que AVPlayer
  # no demuxa. Sin este pod la app compila igual (`#if canImport`) y ofrece
  # "Abrir en VLC".
  #
  #   xcodegen generate
  #   pod install
  #   open PolliStream.xcworkspace
  # Versión exacta a propósito: el CI no versiona Podfile.lock (no hay Mac
  # aquí para generarlo), así que fijar la versión mantiene las builds
  # reproducibles.
  pod 'MobileVLCKit', '3.7.5'
end
