# Switch identity-mapped (IOMMU-bypassing) groups to DMA translation for EAC v2.
# Only groups whose devices have no bound driver are changed (the kernel
# requires that); AMD GPUs keep the kernel's identity default, which EAC accepts.
sys=${SYS_ROOT:-/sys}
for group in "$sys"/kernel/iommu_groups/*; do
  [[ "$(cat "$group/type" 2>/dev/null)" == identity ]] || continue
  skip=''
  for dev in "$group"/devices/*; do
    if [[ "$(cat "$dev/vendor" 2>/dev/null)" == 0x1002 && "$(cat "$dev/class" 2>/dev/null)" == 0x03* ]]; then
      skip='AMD GPU'
    elif [[ -e "$dev/driver" ]]; then
      skip="driver $(basename "$(readlink -f "$dev/driver")") is bound to ${dev##*/}"
    fi
    [[ -z "$skip" ]] || break
  done
  if [[ -n "$skip" ]]; then
    [[ "$skip" == 'AMD GPU' ]] || echo "eac-iommu-translate: leaving ${group##*/} in identity mode: $skip" >&2
    continue
  fi
  if echo DMA > "$group/type"; then
    echo "eac-iommu-translate: group ${group##*/} now uses DMA translation"
  else
    echo "eac-iommu-translate: could not switch group ${group##*/} to DMA" >&2
  fi
done
