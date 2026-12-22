# Maintainer: DBeidachazi

pkgname=liblhdcv5
pkgver=0.1.2
pkgrel=1
pkgdesc="LHDC v5 Bluetooth encoder library"
url="https://github.com/DBeidachazi/liblhdcv5"
arch=(x86_64)
license=(Apache-2.0 BSD-3-Clause MIT Unicode-3.0)
depends=(glibc libgcc)
makedepends=(git rust)
provides=(liblhdcv5.so)
source=("git+$url#tag=v$pkgver")
b2sums=('fd7755d314cb5452cc1a19fea974630e98705b54385a4f7a3d09be1402bd43ed0b24c0cd641283b36b8bc8e28571e995eb08de2bce0e7290c011d814e5644131')

prepare() {
  cd "$pkgname"
  cargo fetch --locked
}

build() {
  cd "$pkgname"
  make CARGOFLAGS=--frozen
}

check() {
  cd "$pkgname"
  make CARGOFLAGS=--frozen check
}

package() {
  cd "$pkgname"
  make CARGOFLAGS=--frozen DESTDIR="$pkgdir" install
}
