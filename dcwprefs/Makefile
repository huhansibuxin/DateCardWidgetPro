include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = DateCardWidgetProPrefs

DateCardWidgetProPrefs_FILES = DCWRootListController.m
DateCardWidgetProPrefs_INSTALL_PATH = /Library/PreferenceBundles
DateCardWidgetProPrefs_FRAMEWORKS = UIKit
DateCardWidgetProPrefs_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-nullability-completeness -Wno-nullability -Wno-unused-property-ivar -Wno-unused-variable -Wno-unused-function -Wno-unused-parameter -Wno-objc-method-access -Wno-incompatible-pointer-types
# 不链接 Preferences/AltList 符号，运行时动态解析
DateCardWidgetProPrefs_LDFLAGS = -Wl,-undefined,dynamic_lookup

include $(THEOS_MAKE_PATH)/bundle.mk

internal-stage::
	$(ECHO_NOTHING)mkdir -p $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences$(ECHO_END)
	$(ECHO_NOTHING)cp entry.plist $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/DateCardWidgetProPrefs.plist$(ECHO_END)
