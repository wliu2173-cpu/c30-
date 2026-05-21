#!/system/bin/sh

# ══════════════════════════════════════════════════════════════════════
#  【Material Design 色彩系统】
# ══════════════════════════════════════════════════════════════════════
C_RES="\033[0m"
C_CYAN="\033[1;36m"
C_YLW="\033[1;33m"
C_GRN="\033[1;32m"
C_RED="\033[1;31m"
C_MAG="\033[1;35m"
C_BLU="\033[1;34m"
C_GRAY="\033[90m"
C_BOLD="\033[1m"
C_DIM="\033[2m"

# ══════════════════════════════════════════════════════════════════════
#  【路径与日志初始化】
# ══════════════════════════════════════════════════════════════════════
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
RESULT_LOG="$SCRIPT_DIR/iclass_summary.log"
TOKEN_FILE="$SCRIPT_DIR/iclass_token.txt"
true > "$RESULT_LOG"

# ══════════════════════════════════════
#  【用户凭证配置区】
# ══════════════════════════════════════
USER="zmdyz2403080424"
PASS="zmdyz@123456"

# ══════════════════════════════════════════════════════════════════════
#  【随机化仿真工具集】
# ══════════════════════════════════════════════════════════════════════
pick() {
    lst="$1"
    set -- $lst
    idx=$(( $(od -A n -t u1 -N1 /dev/urandom | tr -d ' ') % $# + 1 ))
    eval echo "\$$idx"
}

rand_hex() {
    n="$1"
    out=""
    while [ ${#out} -lt $n ]; do
        out="${out}$(dd if=/dev/urandom bs=1 count=4 2>/dev/null | od -A n -t x1 | tr -d ' \n')"
    done
    echo "${out:0:$n}"
}

rand_letter() {
    idx=$(( $(od -A n -t u1 -N1 /dev/urandom | tr -d ' ') % 26 ))
    printf "\\$(printf '%03o' $((65 + idx)))"
}

rand_u1() { od -A n -t u1 -N1 /dev/urandom | tr -d ' '; }
rand_u2() { od -A n -t u2 -N2 /dev/urandom | tr -d ' '; }

# ── 生成随机设备ID ──
DEV_ID=$(rand_hex 32)

# ── 生成随机User-Agent ──
ANDROID_VERS="10 11 12 13 14"
CHROME_MAJORS="120 124 126 130 134 136 138 140 144 147"
BRANDS="SM RMX CPH PHK ONP LE LGE HW NE ACE"
BUILD_PREFIXES="SKQ1 QKQ1 RKQ1 TKQ1 UKQ1"

AV=$(pick "$ANDROID_VERS")
CM=$(pick "$CHROME_MAJORS")
CM_BUILD=$(( $(rand_u2) % 9000 + 1000 ))
CM_PATCH=$(( $(rand_u1) % 200 ))
BRAND=$(pick "$BRANDS")
NUM4=$(( $(rand_u2) % 9000 + 1000 ))
MODEL="${BRAND}${NUM4}$(rand_letter)"

BUILD_YY=$(( $(rand_u1) % 4 + 21 ))
BUILD_MM=$(( $(rand_u1) % 12 + 1 ))
BUILD_DD=$(( $(rand_u1) % 28 + 1 ))
BUILD_SEQ=$(( $(rand_u1) % 900 + 100 ))
BUILD_PFX=$(pick "$BUILD_PREFIXES")
BUILD="${BUILD_PFX}.$(printf '%02d%02d%02d' $BUILD_YY $BUILD_MM $BUILD_DD).${BUILD_SEQ}"

WK_PATCH=$(( $(rand_u1) % 50 + 1 ))
AW_MINOR=$(( $(rand_u1) % 5 ))
AW_PATCH=$(( $(rand_u1) % 10 ))
APP_MIN=$(( $(rand_u1) % 5 + 1 ))
APP_PAT=$(( $(rand_u1) % 10 ))

UA="Mozilla/5.0 (Linux; Android ${AV}; ${MODEL} Build/${BUILD}; wv) AppleWebKit/537.${WK_PATCH} (KHTML, like Gecko) Version/4.0 Chrome/${CM}.0.${CM_BUILD}.${CM_PATCH} Mobile Safari/537.${WK_PATCH} agentweb/4.${AW_MINOR}.${AW_PAT} MuKunAPP(android,1,android_student-iclass,com.mukun.c30Online,1.${APP_MIN}.${APP_PAT})"

TODAY=$(date +%Y-%m-%d)
BASE="https://pxservice.iclass30.com/gatewayApi"
CURL="curl -s --keepalive-time 60 --connect-timeout 8 --max-time 15 --http1.1"

# ══════════════════════════════════════
#  【Token 鉴权（带缓存）】
# ══════════════════════════════════════
TOKEN=""
[ -f "$TOKEN_FILE" ] && TOKEN=$(cat "$TOKEN_FILE")
if [ -z "$TOKEN" ]; then
    TOKEN=$($CURL "${BASE}/user/portal/newLoginApp?userName=${USER}&password=${PASS}&deviceId=${DEV_ID}&userId=&versionNumber=1.3.5&sourceType=2&terminalType=app_student&serviceVersion=8.0&schoolId=" \
        | grep -o '"token":"[^"]*"' | head -n1 | cut -d'"' -f4)
    [ -n "$TOKEN" ] && echo "$TOKEN" > "$TOKEN_FILE"
fi
[ -z "$TOKEN" ] && echo -e "${C_RED}❌ 登录失败，请检查账号密码${C_RES}" && exit 1

# ══════════════════════════════════════
#  【辅助函数：JSON字段提取】
# ══════════════════════════════════════
gp() { echo "$1" | grep -o "\"$2\":[^,}]*" | head -n1 | sed "s/\"$2\"://" | tr -d '"'; }

# ══════════════════════════════════════
#  【1. 个人档案信息卡片】
# ══════════════════════════════════════
INFO_RES=$($CURL -X POST -H "token: $TOKEN" -d "token=$TOKEN&serviceVersion=8.0&schoolId=" "${BASE}/user/user/getMyInfo")

# 头部横幅
echo -e "\n${C_BOLD}${C_CYAN}╔══════════════════════════════════════════════════════════════════════╗${C_RES}"
echo -e "${C_BOLD}${C_CYAN}║                    📱 iClass 智慧考勤系统                            ║${C_RES}"
echo -e "${C_BOLD}${C_CYAN}╚══════════════════════════════════════════════════════════════════════╝${C_RES}\n"

# 个人档案卡片
echo -e "${C_BOLD}👤 个人档案信息${C_RES}"
echo -e "${C_GRAY}┌─────────────────────────────────────────────────────────────────────┐${C_RES}"
printf " ${C_BOLD}姓名${C_RES}       : ${C_YLW}%s${C_RES}\n" "$(gp "$INFO_RES" displayName)"
printf " ${C_BOLD}性别${C_RES}       : %s\n" "$(gp "$INFO_RES" sex)"
printf " ${C_BOLD}学号${C_RES}       : %s\n" "$(gp "$INFO_RES" employeeNumber)"
printf " ${C_BOLD}用户名${C_RES}     : %s\n" "$(gp "$INFO_RES" userName)"
printf " ${C_BOLD}学校${C_RES}       : ${C_MAG}%s${C_RES}\n" "$(gp "$INFO_RES" schoolName)"
printf " ${C_BOLD}头像${C_RES}       : ${C_DIM}%s${C_RES}\n" "$(gp "$INFO_RES" avatorUrl)"
printf " ${C_BOLD}用户ID${C_RES}     : ${C_DIM}%s${C_RES}\n" "$(gp "$INFO_RES" id)"
echo -e "${C_GRAY}└─────────────────────────────────────────────────────────────────────┘${C_RES}\n"

# ══════════════════════════════════════
#  【2. 今日课程及活动列表】
# ══════════════════════════════════════
LIST_RES=$($CURL -H "token: $TOKEN" -H "user-agent: $UA" \
    "${BASE}/faceteach/stu/getListByAll?startDate=${TODAY}&endDate=${TODAY}&page=1&pageSize=10")

echo -e "${C_BOLD}📅 今日课程活动清单 — ${C_CYAN}${TODAY}${C_RES}"
echo -e "${C_GRAY}┌─────────────────────────────────────────────────────────────────────┐${C_RES}"

COURSE_FOUND=0
echo "$LIST_RES" | sed 's/{"/\n/g' | while read -r line; do
    [ "${line#*courseName}" = "$line" ] && continue

    COURSE_FOUND=1
    C_NAME=$(echo "$line" | grep -o '"courseName":"[^"]*"' | cut -d'"' -f4)
    C_ID=$(echo "$line"   | grep -o '"id":"[^"]*"' | head -n1 | cut -d'"' -f4)
    C_ST=$(echo "$line"   | grep -o '"startDate":[0-9]*' | cut -d':' -f2)
    C_ET=$(echo "$line"   | grep -o '"endDate":[0-9]*'   | cut -d':' -f2)

    echo -e "  ${C_BOLD}📖 ${C_CYAN}${C_NAME}${C_RES}"
    echo -e "     🆔 课堂ID   : ${C_DIM}${C_ID}${C_RES}"
    echo -e "     ⏰ 课程时段 : ${C_YLW}$(date -d @${C_ST:0:10} "+%H:%M") - $(date -d @${C_ET:0:10} "+%H:%M")${C_RES}"
    echo -e "     ${C_GRAY}───────────────────────────────────────────────────────────────${C_RES}"

    ACT_RES=$($CURL -H "token: $TOKEN" -H "user-agent: $UA" \
        "${BASE}/faceteach/activity/stu/list?classState=2&faceTeachId=$C_ID")

    # 修复作用域陷阱：利用代码块 {...} 承接管道流，确保ACTIVITY_COUNT在判断时不出子Shell
    echo "$ACT_RES" | sed 's/{"/\n/g' | {
        ACTIVITY_COUNT=0
        while read -r act; do
            [ "${act#*activityType}" = "$act" ] && continue
            A_TYPE=$(echo "$act" | grep -o '"activityType":[0-9]*' | cut -d':' -f2)
            [ "$A_TYPE" != "1" ] && [ "$A_TYPE" != "9" ] && continue
            ACTIVITY_COUNT=$((ACTIVITY_COUNT + 1))

            A_PAT=$(echo "$act"   | grep -o '"activityPattern":[0-9]*' | cut -d':' -f2)
            A_TITLE=$(echo "$act" | grep -o '"title":"[^"]*"'           | cut -d'"' -f4)
            A_ID=$(echo "$act"    | grep -o '"id":"[^"]*"' | head -n1   | cut -d'"' -f4)
            A_ST=$(echo "$act"    | grep -o '"startDate":"[^"]*"'       | cut -d'"' -f4)
            A_ET=$(echo "$act"    | grep -o '"endDate":"[^"]*"'         | cut -d'"' -f4)

            # 并行获取签到数据
            TMP_S="$SCRIPT_DIR/.iclass_s_${A_ID}"
            TMP_P="$SCRIPT_DIR/.iclass_p_${A_ID}"
            $CURL -H "token: $TOKEN" \
                "${BASE}/faceteach/sign/study/getStudyData?signId=$A_ID" > "$TMP_S" &
            $CURL -H "token: $TOKEN" \
                "${BASE}/faceteach/activity/partInStat?activityId=$A_ID" > "$TMP_P" &
            wait

            S_RES=$(cat "$TMP_S" 2>/dev/null); rm -f "$TMP_S"
            P_RES=$(cat "$TMP_P" 2>/dev/null); rm -f "$TMP_P"

            S_STATE=$(echo "$S_RES" | grep -o '"studySignState":[0-9]*' | cut -d':' -f2)
            S_TIME=$(echo "$S_RES"  | grep -o '"studyTime":[0-9]*'      | cut -d':' -f2)
            ATT_C=$(echo "$P_RES"   | grep -o '"attendCount":[0-9]*'    | cut -d':' -f2)
            ALL_C=$(echo "$P_RES"   | grep -o '"allCount":[0-9]*'       | cut -d':' -f2)

            case "$A_PAT" in 1) M="普通";; 2) M="手势";; 3) M="扫码";; *) M="未知";; esac
            [ "$A_TYPE" = "1" ] && T="签到" || T="签退"

            echo -e "     ┌─ ${C_MAG}🎯 ${M}-${T}${C_RES}"
            echo -e "     │   📌 标题   : ${C_YLW}${A_TITLE}${C_RES}"
            echo -e "     │   🆔 活动ID : ${C_DIM}${A_ID}${C_RES}"
            echo -e "     │   📊 参与   : ${C_GRN}${ATT_C:-0}${C_RES} / ${ALL_C:-0}"
            echo -e "     │   🕐 开始   : ${A_ST}"
            echo -e "     │   🕒 结束   : ${A_ET:-未结束}"

            # 执行签到/签退逻辑
            if [ -n "$A_ET" ]; then
                if [ "$S_STATE" = "1" ]; then
                    # 修改处：拆分颜色，已结束红色，已完成绿色
                    echo -e "     │   ✅ 状态   : ${C_RED}已结束${C_RES}·${C_GRN}已完成${C_RES} (${C_DIM}$(date -d @${S_TIME:0:10} "+%H:%M:%S")${C_RES})"
                else
                    echo -e "     │   ❌ 状态   : ${C_RED}已结束·缺勤${C_RES}"
                fi
            elif [ "$S_STATE" = "1" ]; then
                echo -e "     │   ✅ 状态   : ${C_GRN}已完成${C_RES} (${C_DIM}$(date -d @${S_TIME:0:10} "+%H:%M:%S")${C_RES})"
            else
                # 获取签到模式数据
                PD=""
                if [ "$A_PAT" = "2" ]; then
                    PD=$($CURL -H "token: $TOKEN" "${BASE}/faceteach/sign/get?signId=$A_ID" \
                        | grep -o '"signPatternData":"[^"]*"' | cut -d'"' -f4 \
                        | sed 's/\[/%5B/g; s/\]/%5D/g; s/,/%2C/g')
                elif [ "$A_PAT" = "3" ]; then
                    PD=$($CURL -H "token: $TOKEN" \
                        "${BASE}/faceteach/sign/updateSignCodeById?signId=${A_ID}&faceTeachId=${C_ID}" \
                        | grep -o '"signPatternData":"[^"]*"' | cut -d'"' -f4)
                fi

                PR=$($CURL -X POST -H "token: $TOKEN" -H "user-agent: $UA" \
                    -d "signPatternData=${PD}&signId=${A_ID}&centerPoint=%7B%7D" \
                    "${BASE}/faceteach/sign/study/participate")

                if echo "$PR" | grep -q '"code":200'; then
                    echo -e "     │   🚀 状态   : ${C_GRN}自动签到成功${C_RES}"
                    echo -e "${C_GRN}✅ [成功]${C_RES} ${C_NAME} | ${M}-${T} (${A_TITLE})" >> "$RESULT_LOG"
                else
                    echo -e "     │   ⚠️ 状态   : ${C_RED}执行失败${C_RES}"
                    echo -e "${C_RED}❌ [失败]${C_RES} ${C_NAME} | ${M}-${T} | 原因: ${PR}" >> "$RESULT_LOG"
                fi
            fi
            echo -e "     └─${C_GRAY}─────────────────────────────────────────────────────────────${C_RES}"
        done
        
        # 将 if 判断放入同级 block 以获取真实的 ACTIVITY_COUNT
        if [ $ACTIVITY_COUNT -eq 0 ]; then
            echo -e "     ${C_DIM}📭 该课程暂无待处理的签到/签退活动${C_RES}"
        fi
    }
    
    echo -e "  ${C_GRAY}─────────────────────────────────────────────────────────────────${C_RES}"
done

echo -e "${C_GRAY}└─────────────────────────────────────────────────────────────────────┘${C_RES}\n"

# ══════════════════════════════════════
#  【3. 执行结果汇总面板】
# ══════════════════════════════════════
echo -e "${C_BOLD}${C_CYAN}╔══════════════════════════════════════════════════════════════════════╗${C_RES}"
echo -e "${C_BOLD}${C_CYAN}║                      📋 考勤执行结果汇总                              ║${C_RES}"
echo -e "${C_BOLD}${C_CYAN}╠══════════════════════════════════════════════════════════════════════╣${C_RES}"

if [ -s "$RESULT_LOG" ]; then
    while IFS= read -r line; do
        echo -e "${C_BOLD}${C_CYAN}║${C_RES}  ${line}${C_BOLD}${C_CYAN}║${C_RES}"
    done < "$RESULT_LOG"
else
    echo -e "${C_BOLD}${C_CYAN}║${C_RES}  ${C_DIM}✨ 没有需要执行的考勤任务，一切正常 ✨${C_RES}            ${C_BOLD}${C_CYAN}║${C_RES}"
fi

echo -e "${C_BOLD}${C_CYAN}╚══════════════════════════════════════════════════════════════════════╝${C_RES}\n"
