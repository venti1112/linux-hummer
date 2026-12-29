# Hummer firmware

These files are installed into `/usr/lib/firmware` in the Arch Linux ARM rootfs image. They were extracted from the OnePlus Ace 5 Pro stock `PKR110_17.0.0.102(CN01)` images and are kept in the same layout as the kernel's firmware loader expects.

| Path | Source | Consumer |
| --- | --- | --- |
| `ath12k/WCN7860/hw2.0/` | stock `modem.img` `image/peach/` | `ath12k` WCN7860 Wi-Fi |
| `qca/gngbtfw20.mbn`, `qca/gngbtnv20.*` | stock `bluetooth.img` `::/image` | `btqca` WCN7860 Bluetooth |
| `qcom/gen80000_*`, `qcom/sm8750/gen80000_zap.mbn` | stock `vendor.img:/firmware/` | Adreno 830 GPU |
| `qcom/sm8750/adsp.*`, `qcom/sm8750/adsp_dtb.*` | stock `modem.img:/image/` | Q6V5 ADSP |
| `qcom/sm8750/modem.*`, `qcom/sm8750/modem_dtb.*`, `qcom/sm8750/modemr.jsn` | stock `modem.img:/image/` | Q6V5 MPSS modem |
| `qcom/sm8750/ipa_fws.*`, `qcom/sm8750/fw_ipa_gsi_5.5_p.elf` | stock `modem.img:/image/` | IPA v5.5 data path |
| `qcom/sm8750/modem_oem/`, `qcom/sm8750/modem_pr/` | stock `modem.img:/image/` | modem OEM data and carrier configuration, served by tqftpserv |
| `qcom/sm8750/sipa.bin` | audio vendor firmware | SIA9177 speaker amplifiers |

The original per-directory `SHA256SUMS` files are kept alongside the extracted files. Do not replace a blob from a different OnePlus build without checking the firmware version and the driver's expected naming.
