TARGET = iphone:clang:9.3:7.0
ARCHS = armv7

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = TextNowClassic

TextNowClassic_FILES = \
	main.m \
	TNAppDelegate.m \
	TNAPIClient.m \
	TNKeychain.m \
	TNLoginViewController.m \
	TNInboxViewController.m \
	TNThreadViewController.m \
	TNSettingsViewController.m \
	TNTheme.m \
	TNVoiPService.m \
	TNVoiPViewController.m

TextNowClassic_FRAMEWORKS = UIKit Foundation Security QuartzCore
TextNowClassic_CFLAGS = -fobjc-arc -Wall -Wno-deprecated-declarations
TextNowClassic_RESOURCE_DIRS = Resources
TextNowClassic_INSTALL_PATH = /Applications

include $(THEOS_MAKE_PATH)/application.mk
