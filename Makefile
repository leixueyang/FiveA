TARGET := iphone:clang:latest:16.4
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = FiveA
FiveA_FILES = Tweak.x
FiveA_CFLAGS = -fobjc-arc
FiveA_FRAMEWORKS = Foundation UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
