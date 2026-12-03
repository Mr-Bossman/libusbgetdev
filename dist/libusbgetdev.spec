Name:           libusbgetdev
Version:        0.1.0
Release:        %autorelease
Summary:        Correlate USB devices with block or character devices

License:        LGPL-2.1-or-later
URL:            https://github.com/Mr-Bossman/libusbgetdev
Source0:        https://github.com/Mr-Bossman/libusbgetdev/archive/refs/tags/v%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  pkgconfig(libusb-1.0)

%description
libusbgetdev is a library for USB device to block or character device
correlation on Linux, macOS, and Windows.

%package devel
Summary:        Development files for libusbgetdev
Requires:       %{name} = %{version}-%{release}
Requires:       pkgconfig(libusb-1.0)

%description devel
Development files for libusbgetdev, including the static library,
headers, and pkg-config metadata.

%prep
%autosetup

%build
%set_build_flags
# The Makefile sets CFLAGS itself, so pass the distro flags explicitly.
%make_build \
    CFLAGS="%{optflags} -Wall -Wextra -fPIC $(pkg-config --cflags libusb-1.0)" \
    LDFLAGS="$(pkg-config --libs libusb-1.0)" \
    PREFIX=%{_prefix} LIBDIR=%{_libdir}

%install
install -d %{buildroot}%{_includedir}/libusbgetdev
install -m 644 src/libusbgetdev.h %{buildroot}%{_includedir}/libusbgetdev/
install -d %{buildroot}%{_libdir}
install -m 755 build/libusbgetdev.so %{buildroot}%{_libdir}/
install -m 644 build/libusbgetdev.a %{buildroot}%{_libdir}/
install -d %{buildroot}%{_libdir}/pkgconfig
install -m 644 build/libusbgetdev.pc %{buildroot}%{_libdir}/pkgconfig/

%files
%license LICENSE.md
%doc Readme.md
%{_libdir}/libusbgetdev.so

%files devel
%{_includedir}/libusbgetdev/
%{_libdir}/libusbgetdev.a
%{_libdir}/pkgconfig/libusbgetdev.pc

%changelog
%autochangelog
