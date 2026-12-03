#
# Copyright (C) 2024 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Build Infinity-X with GApps by default; set WITH_GAPPS=false for Vanilla
WITH_GAPPS ?= true

# Inherit from m51 device
$(call inherit-product, device/samsung/m51/device.mk)

# Inherit Project Infinity-X product configuration
$(call inherit-product, vendor/infinity/config/common_full_phone.mk)

# Maintainer & boot animation
INFINITY_MAINTAINER := Arnav3078
TARGET_BOOT_ANIMATION_RES := 1080

# Device identifier. This must come after all inclusions.
PRODUCT_NAME := infinity_m51
PRODUCT_DEVICE := m51
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-M515F
PRODUCT_MANUFACTURER := samsung

# Use the latest approved GMS/stock identifiers (M51 latest stock Android 12)
PRODUCT_GMS_CLIENTID_BASE := android-samsung

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="m51nsxx-user 12 SP1A.210812.016 M515FXXS6DXE3 release-keys" \
    BuildFingerprint=samsung/m51nsxx/qssi:12/SP1A.210812.016/M515FXXS6DXE3:user/release-keys \
    DeviceProduct=m51nsxx \
    SystemName=m51nsxx
