#!/bin/bash
# setup-registry-mirror.sh — cho containerd của k3s kéo image từ registry nội bộ (namespace platform)
#
# Chạy trên TỪNG node (master + 3 worker), cần sudo:
#   sudo ./setup-registry-mirror.sh             # chỉ ghi file, KHÔNG restart (an toàn khi đang đo)
#   sudo ./setup-registry-mirror.sh --restart   # ghi file rồi restart k3s / k3s-agent
#
# Làm lần lượt từng node, đợi `kubectl get nodes` Ready rồi mới sang node tiếp theo.
# Registry phải được ghim clusterIP = REGISTRY_IP (xem Service `registry` ở namespace platform).

set -e

REGISTRY_NAME="registry.platform.svc.cluster.local:5000"
REGISTRY_IP="10.43.31.207"
FILE=/etc/rancher/k3s/registries.yaml

if [ "$(id -u)" -ne 0 ]; then
  echo "Cần chạy bằng sudo."; exit 1
fi

CONTENT="mirrors:
  \"${REGISTRY_NAME}\":
    endpoint:
      - \"http://${REGISTRY_IP}:5000\""

if [ -f "$FILE" ] && [ "$(cat "$FILE")" != "$CONTENT" ]; then
  # Không ghi đè cấu hình khác (ví dụ mirror/credential có sẵn).
  echo "❌ $FILE đã có và khác nội dung mong muốn. Gộp tay rồi chạy lại."; exit 1
fi

mkdir -p "$(dirname "$FILE")"
printf '%s\n' "$CONTENT" > "$FILE"
echo "✅ Đã ghi $FILE trên $(hostname)"

if [ "$1" != "--restart" ]; then
  echo "Chưa restart. Khi sẵn sàng: sudo ./setup-registry-mirror.sh --restart"
  exit 0
fi

if systemctl list-unit-files | grep -q '^k3s-agent.service'; then SVC=k3s-agent; else SVC=k3s; fi
echo "Restart $SVC..."
systemctl restart "$SVC"
echo "✅ Đã restart $SVC. Kiểm tra: kubectl get nodes (node này phải Ready)"
