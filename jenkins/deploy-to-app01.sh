
#!/usr/bin/env bash
set -Eeuo pipefail

# VProfile deployment configuration
STAGED_WAR="/tmp/vprofile-v2.war"
WEBAPPS_DIR="/usr/local/tomcat/webapps"
BACKUP_DIR="/opt/vprofile-backups"

NEW_WAR="$WEBAPPS_DIR/ROOT.war"
NEW_WAR_TMP="$WEBAPPS_DIR/ROOT.war.new"

TIMESTAMP="$(date +%Y%m%d-%H%M%S)-$$"
OLD_WAR_BACKUP="$BACKUP_DIR/ROOT-$TIMESTAMP.war"
OLD_ROOT_BACKUP="$BACKUP_DIR/ROOT-$TIMESTAMP"

ROLLBACK_REQUIRED=false
DEPLOYMENT_COMPLETED=false

echo "Starting VProfile deployment..."

# Prevent concurrent deployments
exec 9>/tmp/vprofile-deploy.lock
if ! flock -n 9; then
    echo "ERROR: Another deployment is running."
    exit 1
fi

# Validate staged WAR
if [[ ! -s "$STAGED_WAR" ]]; then
    echo "ERROR: Staged WAR not found."
    exit 1
fi

if ! sudo test -f "$NEW_WAR"; then
    echo "ERROR: Existing ROOT.war not found."
    exit 1
fi

sudo mkdir -p "$BACKUP_DIR"


rollback() {
    local exit_code=$?

    if [[ "$DEPLOYMENT_COMPLETED" == true ]]; then
        return
    fi

    if [[ "$ROLLBACK_REQUIRED" == true ]]; then
        echo "Deployment failed. Starting rollback..."

        sudo systemctl stop tomcat || true

        # Remove the new WAR only if the old WAR backup exists.
        if sudo test -f "$OLD_WAR_BACKUP"; then
            sudo rm -f "$NEW_WAR" "$NEW_WAR_TMP"
            sudo mv "$OLD_WAR_BACKUP" "$NEW_WAR"
        else
            echo "WARNING: Previous WAR backup not found."
            echo "Keeping the existing ROOT.war untouched."
        fi

        # Restore previous exploded application if backed up.
        if sudo test -d "$OLD_ROOT_BACKUP"; then
            sudo rm -rf "$WEBAPPS_DIR/ROOT"
            sudo mv "$OLD_ROOT_BACKUP" "$WEBAPPS_DIR/ROOT"
        fi

        sudo systemctl reset-failed tomcat || true

        if sudo test -f "$NEW_WAR"; then
            sudo systemctl start tomcat || true
        else
            echo "WARNING: No ROOT.war available. Tomcat was not started."
        fi

        echo "Rollback attempted. Verify Tomcat and application status."
    fi

    exit "$exit_code"
}

trap rollback ERR

echo "Stopping Tomcat..."
sudo systemctl stop tomcat
sudo systemctl reset-failed tomcat || true

if sudo systemctl is-active --quiet tomcat; then
    echo "ERROR: Tomcat is still running."
    exit 1
fi

ROLLBACK_REQUIRED=true

echo "Backing up current deployment..."
sudo mv "$NEW_WAR" "$OLD_WAR_BACKUP"

if sudo test -d "$WEBAPPS_DIR/ROOT"; then
    sudo mv "$WEBAPPS_DIR/ROOT" "$OLD_ROOT_BACKUP"
fi

echo "Installing new WAR..."
sudo install -o tomcat -g tomcat -m 0640 \
    "$STAGED_WAR" "$NEW_WAR_TMP"

sudo mv "$NEW_WAR_TMP" "$NEW_WAR"

echo "Starting Tomcat..."
sudo systemctl start tomcat

echo "Waiting for application health check..."

for attempt in $(seq 1 30); do
    if sudo systemctl is-active --quiet tomcat; then
        HTTP_CODE=$(curl -sS -o /dev/null \
            -w "%{http_code}" http://localhost:8080/ || true)

        if [[ "$HTTP_CODE" == "200" || "$HTTP_CODE" == "302" ]]; then
            DEPLOYMENT_COMPLETED=true
            ROLLBACK_REQUIRED=false
            trap - ERR

            echo "SUCCESS: VProfile deployment completed."
            echo "HTTP Status: $HTTP_CODE"
            echo "Backup: $OLD_WAR_BACKUP"
            exit 0
        fi
    fi

    sleep 2
done

echo "ERROR: Application health check failed."
false
