export TARGET = iphone:clang:latest:16.0
export ARCHS = arm64e

INSTALL_TARGET_PROCESSES = SpringBoard chronod
export _THEOS_PLATFORM_DPKG_DEB_COMPRESSION = gzip

# roothide 官方 fork theos
THEOS_PACKAGE_SCHEME ?= roothide
export THEOS_PACKAGE_SCHEME

TWEAK_NAME = DateCardWidgetPro

DateCardWidgetPro_FILES = Tweak.xm DCWData.m DCWCardView.m
DateCardWidgetPro_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-nullability-completeness -Wno-nullability -Wno-unused-property-ivar -Wno-unused-variable -Wno-unused-function -Wno-unused-parameter -Wno-objc-method-access -Wno-incompatible-pointer-types
DateCardWidgetPro_FRAMEWORKS = UIKit
ERROR_ON_WARNINGS = 0

include $(THEOS)/makefiles/common.mk
include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += dcwprefs
include $(THEOS_MAKE_PATH)/aggregate.mk
