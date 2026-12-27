#!/usr/bin/env python3
"""Apply once to an unmodified ATK-DLRK3568 Linux 6.1 v1.3.0 checkout."""
from pathlib import Path as P
import os
os.chdir(P(__file__).resolve().parent / 'sdk')
chip=P('device/rockchip/.chips/rk3566_rk3568')
dt=P('kernel-6.1/arch/arm64/boot/dts/rockchip')
kc=P('kernel-6.1/arch/arm64/configs')
br=P('buildroot/configs')
ub=P('u-boot')
model='my-board (ATK-DLRK3568B V1.0)'
def create(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    with path.open('x') as f: f.write(data)
    print(path)
def replace(data,old,new):
    if old not in data: raise ValueError(old)
    return data.replace(old,new)
def insert(path,anchor,extra):
    s=path.read_text()
    if extra in s: raise ValueError(path)
    path.write_text(replace(s,anchor,extra+anchor))
cfg=(chip/'01_atk_dlrk3568_automipi_hdmi_defconfig').read_text()
cfg=replace(cfg,'RK_UBOOT_CFG="alientek_rk3568"','RK_UBOOT_CFG="my-board-rk3568"')
for a,b in [('alientek_rk3568','my-board'),('rk3568-alientek','rk3568-my-board'),('ATK-DLRK3568','my-board'),('parameter-buildroot-fit.txt','parameter-my-board.txt')]:
    cfg=replace(cfg,a,b)
create(chip/'my-board_defconfig',cfg)
create(chip/'parameter-my-board.txt',(chip/'parameter-buildroot-fit.txt').read_text())
create(kc/'my-board_defconfig',(kc/'alientek_rk3568_defconfig').read_text())
create(dt/'rk3568-my-board.dtsi',replace((dt/'rk3568-alientek.dtsi').read_text(),'Alientek ATK-DLRK3568 Board',model))
screens={'720x1280':12,'1080x1920':341,'800x1280':702}
rules=''
mapping="DTBS['my-board'] = OrderedDict([\n"
for res,adc in screens.items():
    basename=f'rk3568-my-board-mipi{res}-hdmi'
    create(dt/(basename+'.dts'),replace((dt/f'rk3568-alientek-mipi{res}-hdmi.dts').read_text(),'rk3568-alientek.dtsi','rk3568-my-board.dtsi'))
    rules+=f'dtb-$(CONFIG_ARCH_ROCKCHIP) += {basename}.dtb\n'
    mapping+=f"    ('{basename}', '#_saradc_ch2={adc}'),\n"
insert(dt/'Makefile','dtb-$(CONFIG_ARCH_ROCKCHIP) += rk3568-alientek-mipi720x1280-hdmi.dtb',rules)
insert(P('kernel-6.1/scripts/mkmultidtb.py'),"DTBS['ATK-DLRK3568'] =",mapping+'])\n\n')
create(ub/'configs/my-board-rk3568_defconfig',replace((ub/'configs/alientek_rk3568_defconfig').read_text(),'rk3568-alientek','rk3568-my-board'))
create(ub/'arch/arm/dts/rk3568-my-board.dts',replace((ub/'arch/arm/dts/rk3568-alientek.dts').read_text(),'Rockchip RK3568 Evaluation Board',model))
for suffix in ['','_recovery']:
    base=(br/('alientek_rk3568'+suffix+'_defconfig')).read_text()
    base+='\nBR2_JLEVEL=3\n'
    if not suffix:
        base+='BR2_TARGET_GENERIC_HOSTNAME="my-board"\n'
        base=replace(base,'board/alientek/atk-dlrk3568/fs-overlay/"','board/alientek/atk-dlrk3568/fs-overlay/ board/my-board/fs-overlay/"')
    create(br/('my-board'+suffix+'_defconfig'),base)
create(P('buildroot/board/my-board/fs-overlay/etc/my-board-release'),'BOARD=my-board\nBASEBOARD="ATK-DLRK3568B V1.0"\nSDK_VERSION=1.3.0\n')

