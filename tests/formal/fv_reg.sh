#!/bin/bash
# Formal runs of verilog-axi's register slices against the pin checkers:
# axi_register (axi_register_fv.sv, AXI4) and axil_register
# (axil_register_fv.sv, AXI4-Lite).
# Usage: fv_reg.sh <axi|axil> <mode: bmc|prove|cover> <depth> <workdir> [rtl-dir]
#   rtl-dir defaults to packages/verilog-axi/rtl (teeth passes a mutated copy)
#   fv_reg.sh teeth <workdir>   planted bugs in a copy of the rtl must FAIL
# $FV_REGTYPE (default 2) sets all five channels' register type (0 bypass,
# 1 simple buffer, 2 skid buffer); $FV_ENGINE and $FV_DEFINES as in run_sby.sh.
set -e
here=$(cd $(dirname $0) && pwd)
root=$here/../..
src=$root/src

if [ "$1" == teeth ]; then
  set +e
  work=$2; rm -rf $work; mkdir -p $work; work=$(cd $work && pwd)
  fails=0
  # name ~ ip ~ file (under rtl) ~ sed expression (no '~') ~ reg type
  mutants=(
    # simple buffer: AR accepted while one is held, overwriting it (the lost
    # read shows as a wrong RLAST for the next one)
    "rd-simple-ar-overrun~axi~axi_register_rd.v~s/assign s_axi_arready  = s_axi_arready_reg;/assign s_axi_arready  = 1'b1;/~1"
    # skid buffer: a beat parked in the skid register is dropped
    "rd-skid-drops-ar~axi~axi_register_rd.v~s/temp_m_axi_arvalid_reg <= temp_m_axi_arvalid_next;/temp_m_axi_arvalid_reg <= 1'b0;/~2"
    # skid buffer: the R output drops RLAST
    "rd-skid-no-rlast~axi~axi_register_rd.v~s/assign s_axi_rlast  = s_axi_rlast_reg;/assign s_axi_rlast  = 1'b0;/~2"
    # AXI-Lite: B valid out of reset (A3.1.2)
    "l-wr-b-reset~axil~axil_register_wr.v~s/        s_axil_bvalid_reg <= 1'b0;/        s_axil_bvalid_reg <= 1'b1;/~2"
    # AXI-Lite simple buffer: R withdrawn when READY rises after a stall (A3.2.1)
    "l-rd-r-withdrawn~axil~axil_register_rd.v~s/assign s_axil_rvalid = s_axil_rvalid_reg;/assign s_axil_rvalid = s_axil_rvalid_reg \&\& !s_axil_rready;/~1"
  )
  for m in "${mutants[@]}"; do
    IFS='~' read -r name ip file expr rt <<< "$m"
    d=$work/$name; mkdir -p $d
    cp -r $root/packages/verilog-axi/rtl $d/rtl
    sed -i "$expr" $d/rtl/$file
    if cmp -s $root/packages/verilog-axi/rtl/$file $d/rtl/$file; then
      echo "TEETH $name: mutation did not apply -- FAIL"; fails=$((fails+1)); continue
    fi
    FV_REGTYPE=$rt FV_ENGINE="smtbmc boolector" $0 $ip bmc 12 $d/run $d/rtl > $d/log 2>&1
    if grep -q "DONE (FAIL" $d/log; then
      echo "TEETH $name: caught ($ip type $rt)"
    else
      echo "TEETH $name: NOT caught ($ip type $rt, $(tail -1 $d/log)) -- FAIL"; fails=$((fails+1))
    fi
  done
  if [ $fails -ne 0 ]; then echo "teeth: $fails mutant(s) survived"; exit 1; fi
  echo "teeth: all ${#mutants[@]} mutants caught"
  exit 0
fi

ip=$1; mode=$2; depth=$3; work=$4
rtl=${5:-$root/packages/verilog-axi/rtl}
rt=${FV_REGTYPE:-2}
engine=${FV_ENGINE:-smtbmc boolector}
abc=; [[ $engine == abc* ]] && abc=1
defines=$FV_DEFINES; [ $mode == cover ] && defines="$defines -DFV_COVER"
top=${ip}_register_fv
if [ $ip == axi ]; then
  pkgs="$src/core/fw_proto_axi4_defs_pkg.sv $src/checker/axi4_checker.sv"
else
  pkgs="$src/core/fw_proto_axi4l_defs_pkg.sv $src/checker/axi4l_checker.sv"
fi
mkdir -p $work; work=$(cd $work && pwd)
sv2v --exclude=Assert -DFORMAL $defines $pkgs $here/$top.sv > $work/$top.v
cp $rtl/${ip}_register.v $rtl/${ip}_register_wr.v $rtl/${ip}_register_rd.v $work/
name=${top}_${mode}_t$rt
cat > $work/$name.sby <<SBY
[options]
mode $mode
depth $depth
${abc:+vcd_sim on}

[engines]
$engine

[script]
read_verilog -sv -formal $top.v
read_verilog ${ip}_register.v ${ip}_register_wr.v ${ip}_register_rd.v
chparam -set AW_REG_TYPE $rt -set W_REG_TYPE $rt -set B_REG_TYPE $rt -set AR_REG_TYPE $rt -set R_REG_TYPE $rt $top
prep -top $top
${abc:+flatten; opt -full; techmap; opt -fast; setundef -anyseq}

[files]
$work/$top.v
$work/${ip}_register.v
$work/${ip}_register_wr.v
$work/${ip}_register_rd.v
SBY
cd $work && rm -rf $name && sby -f $name.sby > $name.log 2>&1 && rc=0 || rc=$?
tail -3 $work/$name.log
exit $rc
