#!/usr/bin/env bash
# Runs every tests/vlan fixture on SW-IOL-L2-01 (lab only), sets each
# precondition first, and prints PASS or FAIL against the expected
# Ansible result (ok/changed/failed) and capability outcome.
# Run from ansible/:  bash tests/vlan/run_suite.sh
H=SW-IOL-L2-01
OUT=reports/vlan/suite; mkdir -p $OUT; : > $OUT/summary.txt
cfg() { ansible $H -m cisco.ios.ios_config -a "$1" >/dev/null 2>&1; }
mk()  { if [ -n "$2" ]; then cfg "{\"parents\":\"vlan $1\",\"lines\":[\"name $2\"]}"; else cfg "{\"lines\":[\"vlan $1\"]}"; fi; }
rm_() { cfg "{\"lines\":[\"no vlan $1\"]}"; }
P='"parents":"interface Ethernet0/2"'
access() { cfg "{$P,\"lines\":[\"no switchport trunk allowed vlan\",\"switchport mode access\",\"switchport access vlan $1\"]}"; }
trunk()  { cfg "{$P,\"lines\":[\"no switchport access vlan\",\"switchport trunk encapsulation dot1q\",\"switchport mode trunk\",\"switchport trunk allowed vlan $1\"]}"; }
# run NAME EXPECT_STATUS EXPECT_OUTCOME [extra ansible-playbook args]
run() {
  n=$1; es=$2; eo=$3; shift 3
  timeout 240 ansible-playbook playbooks/vlan.yml -l $H --extra-vars @tests/vlan/$n.yml "$@" > $OUT/$n.txt 2>&1
  line=$(grep -E "^$H +:" $OUT/$n.txt)
  f=$(echo "$line" | sed -E 's/.*failed=([0-9]+).*/\1/'); c=$(echo "$line" | sed -E 's/.*changed=([0-9]+).*/\1/')
  if [ -z "$line" ]; then gs=norecap; elif [ "$f" != 0 ]; then gs=failed; elif [ "$c" != 0 ]; then gs=changed; else gs=ok; fi
  go=$(grep -o '"outcome": "[a-z]*"' $OUT/$n.txt | head -1 | sed -E 's/.*: "(.*)"/\1/'); [ -z "$go" ] && go=-
  if [ "$gs" = "$es" ] && [ "$go" = "$eo" ]; then r=PASS; else r=FAIL; fi
  printf '%s %-48s got=%s/%s expected=%s/%s\n' $r "$n$*" $gs $go $es $eo | tee -a $OUT/summary.txt
}
echo "== Provisioning"
rm_ 100; run create_no_name changed provisioned
rm_ 101; run create_with_name changed provisioned
mk 110; run create_already_exists ok compliant
mk 111 LOGISTICS; run create_already_exists_matching_name ok compliant
mk 112 ENGINEERING; run create_existing_different_name changed remediated
echo "== Verification"
mk 120; run verify_vlan_present ok compliant
mk 121 FINANCE; run verify_vlan_present_matching_name ok compliant
mk 122 WAREHOUSE; run verify_vlan_present_different_name ok noncompliant
rm_ 999; run verify_vlan_absent ok noncompliant
echo "== Removal"
mk 700; run delete_existing_unused changed removed
rm_ 701; run delete_already_absent ok compliant
access 112; run delete_blocked_by_access_port ok blocked
mk 100; trunk 100; run delete_blocked_by_trunk ok blocked
echo "== Check mode"
rm_ 300; run check_mode_change_required changed - --check
mk 301; run check_mode_no_change_required ok compliant --check
mk 703; run check_mode_delete_required changed - --check
rm_ 704; run check_mode_delete_no_change_required ok compliant --check
access 112; run check_mode_delete_blocked_by_access_port ok blocked --check
trunk 100; run check_mode_delete_blocked_by_trunk ok blocked --check
echo "== Idempotency (run 1 then run 2)"
rm_ 200; run idempotent_create_no_name changed provisioned; run idempotent_create_no_name ok compliant
rm_ 201; run idempotent_create_named changed provisioned; run idempotent_create_named ok compliant
mk 702; run idempotent_delete changed removed; run idempotent_delete ok compliant
echo "== Name rules (new)"
mk 121 FINANCE; rm_ 132; run create_name_in_use failed -
mk 113 KEEPME; run create_omitted_name_keeps_name ok compliant
ansible $H -m cisco.ios.ios_command -a '{"commands":["show vlan id 113"]}' 2>&1 | grep -q KEEPME && echo "PASS name still KEEPME after create without a name" | tee -a $OUT/summary.txt || echo "FAIL name changed" | tee -a $OUT/summary.txt
echo "== Input validation"
for n in missing_vlan_id non_integer_vlan_id vlan_id_below_range vlan_id_above_range vlan_id_reserved_0 vlan_id_protected_1 vlan_id_reserved_1002_1005 vlan_id_reserved_4095 invalid_vlan_action invalid_vlan_name_characters vlan_name_exceeds_length; do run $n failed -; done
echo "== Failure handling"
run authentication_failure failed -
run unreachable_device failed -
echo "== Cleanup"
trunk 912,913
for v in 100 101 110 111 112 113 120 121 122 200 201 301 703 132; do rm_ $v; done
echo "PASS=$(grep -c '^PASS' $OUT/summary.txt) FAIL=$(grep -c '^FAIL' $OUT/summary.txt)" | tee -a $OUT/summary.txt
