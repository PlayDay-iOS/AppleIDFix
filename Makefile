ARCHS  = armv7 arm64
TARGET = iphone:12.4:10.3

include $(THEOS)/makefiles/common.mk

TWEAK_NAME            = AppleIDFix
AppleIDFix_FILES      = src/AppleIDFix.m
AppleIDFix_CFLAGS     = -fobjc-arc -Wall -Wextra -Wno-undeclared-selector
AppleIDFix_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/tweak.mk

# launchd refuses to load a plist not owned by root, and files copied from
# layout/ keep the owner of the checkout.
before-package::
	$(ECHO_NOTHING)$(FAKEROOT) chown -R 0:0 "$(THEOS_STAGING_DIR)"$(ECHO_END)
