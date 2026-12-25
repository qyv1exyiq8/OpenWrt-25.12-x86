#!/bin/sh
# Remove subscription placeholder nodes from every proxy group.
# Called by /etc/init.d/openclash with the generated config path as $1.
. /usr/share/openclash/ruby.sh
. /usr/share/openclash/log.sh
. /lib/functions.sh

CONFIG_FILE="$1"
LOGTIME=$(date "+%Y-%m-%d %H:%M:%S")
LOG_FILE="/tmp/openclash.log"

ruby -ryaml -rYAML -I "/usr/share/openclash" -E UTF-8 -e "
begin
  value = YAML.load_file('$CONFIG_FILE')
  placeholders = [
    '距离下次重置剩余：26 天',
    '请打开代理软件的ipv6功能以使用部分线路',
    'tg群:https://t.me/muguacloud2',
    '以下均为中转流媒体节点',
    '以下均解锁流媒体'
  ]
  if value.is_a?(Hash) && value['proxy-groups'].is_a?(Array)
    value['proxy-groups'].each do |group|
      if group.is_a?(Hash) && group['proxies'].is_a?(Array)
        group['proxies'] -= placeholders
      end
    end
  end
  File.open('$CONFIG_FILE', 'w') { |f| f.write(YAML.dump(value)) }
rescue Exception => e
  puts '${LOGTIME} [error] Remove placeholder nodes failed: ' + e.message
end
" >> "$LOG_FILE" 2>&1

exit 0
