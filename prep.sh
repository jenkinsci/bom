#!/usr/bin/env bash
set -euxo pipefail
cd "$(dirname "${0}")"

source incrementals.sh

mvn clean -Djenkins.test.timeout=360 install ${SAMPLE_PLUGIN_OPTS:-} "${INCREMENTALS_PROFILE}"

ALL_LINEZ=$(
	echo weekly
	grep -F '.x</bom>' sample-plugin/pom.xml | sed -E 's, *<bom>(.+)</bom>,\1,g' | sort -rn
)
: "${LINEZ:=$ALL_LINEZ}"
echo "${LINEZ}" >target/lines.txt

rebuild=false
for LINE in $LINEZ; do
	if $rebuild; then
		mvn -f sample-plugin -Djenkins.test.timeout=360 clean package ${SAMPLE_PLUGIN_OPTS:-} "-P${LINE}" "${INCREMENTALS_PROFILE}"
	else
		rebuild=true
		bash prep-pct.sh
		LINE=$LINE bash prep-megawar.sh
		java \
			-jar target/pct.jar \
			list-plugins \
      --include-plugins copyartifact \
			--war "target/megawar-${LINE}.war" \
			--output "target/plugins.txt"
	fi
	if [[ -n ${CI-} ]]; then
		if [[ ${LINE} != weekly ]]; then
			LINE=$LINE bash prep-megawar.sh
		fi
	fi
done

# produces: target/{plugins.txt,lines.txt}
