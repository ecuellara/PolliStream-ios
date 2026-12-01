platform :ios, '17.0'

target 'PolliStream' do
  use_frameworks!

  # MPEG-TS (.ts), MKV, AVI, WebM y FLV necesitan VLCKit: AVPlayer no los
  # reproduce. Descomenta y ejecuta:
  #
  #   xcodegen generate
  #   pod install
  #   open PolliStream.xcworkspace
  #
  # La app detecta la librería con `#if canImport(MobileVLCKit)`, así que
  # compila igual con el pod activado o desactivado.
  #
  # pod 'MobileVLCKit', '~> 3.6'
end
