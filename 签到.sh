#!/system/bin/sh

C_RES="\033[0m"; C_CYAN="\033[1;36m"; C_YLW="\033[1;33m"
C_GRN="\033[1;32m"; C_RED="\033[1;31m"; C_MAG="\033[1;35m"

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
RESULT_LOG="$SCRIPT_DIR/iclass_summary.log"
TOKEN_FILE="$SCRIPT_DIR/iclass_token.txt"
true > "$RESULT_LOG"

USER="用户名"; PASS="密码"

# ── 随机工具函数 ──
pick() {
    lst=$1; set -- $lst
    idx=$(( $(od -A n -t u1 -N1 /dev/urandom | tr -d ' ') % $# + 1 ))
    eval echo \$$idx
}

rand_hex() {
    n=$1; out=""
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

# ── 随机 DEV_ID ──
DEV_ID=$(rand_hex 32)

# ── 随机 UA ──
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

UA="Mozilla/5.0 (Linux; Android ${AV}; ${MODEL} Build/${BUILD}; wv) AppleWebKit/537.${WK_PATCH} (KHTML, like Gecko) Version/4.0 Chrome/${CM}.0.${CM_BUILD}.${CM_PATCH} Mobile Safari/537.${WK_PATCH} agentweb/4.${AW_MINOR}.${AW_PATCH} MuKunAPP(android,1,android_student-iclass,com.mukun.c30Online,1.${APP_MIN}.${APP_PAT})"

TODAY=$(date +%Y-%m-%d)
BASE="https://pxservice.iclass30.com/gatewayApi"
CURL="curl -s --keepalive-time 60 --connect-timeout 8 --max-time 15 --http1.1"

# ══════════════════════════════════════
# 1. Token（带缓存）
# ══════════════════════════════════════
[ -f "$TOKEN_FILE" ] && TOKEN=$(cat "$TOKEN_FILE")
if [ -z "$TOKEN" ]; then
    TOKEN=$($CURL "${BASE}/user/portal/newLoginApp?userName=${USER}&password=${PASS}&deviceId=${DEV_ID}&userId=&versionNumber=1.3.5&sourceType=2&terminalType=app_student&serviceVersion=8.0&schoolId=" \
        | grep -o '"token":"[^"]*"' | head -n1 | cut -d'"' -f4)
    [ -n "$TOKEN" ] && echo "$TOKEN" > "$TOKEN_FILE"
fi
[ -z "$TOKEN" ] && echo -e "${C_RED}[-] 登录失败${C_RES}" && exit 1

# ══════════════════════════════════════
# 2. 个人档案
# ══════════════════════════════════════
INFO_RES=$($CURL -X POST -H "token: $TOKEN" -d "token=$TOKEN&serviceVersion=8.0&schoolId=" "${BASE}/user/user/getMyInfo")
gp() { echo "$INFO_RES" | grep -o "\"$1\":[^,}]*" | head -n1 | sed "s/\"$1\"://" | tr -d '"'; }

echo ""; echo -e "${C_CYAN}---------- [ 1. 个人档案全量信息 ] ----------${C_RES}"
echo "姓名 (displayName)   : $(gp displayName)"
echo "性别 (sex)           : $(gp sex)"
echo "学号 (employeeNumber): $(gp employeeNumber)"
echo "用户名 (userName)    : $(gp userName)"
echo "学校名称 (schoolName): $(gp schoolName)"
echo "头像地址 (avatorUrl) : $(gp avatorUrl)"
echo "用户 ID (id)         : $(gp id)"
echo "----------------------------------------------"

# ══════════════════════════════════════
# 3. 课程活动
# ══════════════════════════════════════
LIST_RES=$($CURL -H "token: $TOKEN" -H "user-agent: $UA" \
    "${BASE}/faceteach/stu/getListByAll?startDate=${TODAY}&endDate=${TODAY}&page=1&pageSize=10")

echo ""; echo -e "${C_CYAN}---------- [ 2. 今日 ($TODAY) 课程及活动清单 ] ----------${C_RES}"

echo "$LIST_RES" | sed 's/{"/\n/g' | while read -r line; do
    [ "${line#*courseName}" = "$line" ] && continue

    C_NAME=$(echo "$line" | grep -o '"courseName":"[^"]*"' | cut -d'"' -f4)
    C_ID=$(echo "$line"   | grep -o '"id":"[^"]*"' | head -n1 | cut -d'"' -f4)
    C_ST=$(echo "$line"   | grep -o '"startDate":[0-9]*' | cut -d':' -f2)
    C_ET=$(echo "$line"   | grep -o '"endDate":[0-9]*'   | cut -d':' -f2)

    echo -e ">> 课程: ${C_CYAN}$C_NAME${C_RES}"
    echo    "   课堂 ID (faceTeachId): $C_ID"
    echo    "   课程总时段: $(date -d @${C_ST:0:10} "+%H:%M") - $(date -d @${C_ET:0:10} "+%H:%M")"

    ACT_RES=$($CURL -H "token: $TOKEN" -H "user-agent: $UA" \
        "${BASE}/faceteach/activity/stu/list?classState=2&faceTeachId=$C_ID")

    echo "$ACT_RES" | sed 's/{"/\n/g' | while read -r act; do
        [ "${act#*activityType}" = "$act" ] && continue
        A_TYPE=$(echo "$act" | grep -o '"activityType":[0-9]*' | cut -d':' -f2)
        [ "$A_TYPE" != "1" ] && [ "$A_TYPE" != "9" ] && continue

        A_PAT=$(echo "$act"   | grep -o '"activityPattern":[0-9]*' | cut -d':' -f2)
        A_TITLE=$(echo "$act" | grep -o '"title":"[^"]*"'           | cut -d'"' -f4)
        A_ID=$(echo "$act"    | grep -o '"id":"[^"]*"' | head -n1   | cut -d'"' -f4)
        A_ST=$(echo "$act"    | grep -o '"startDate":"[^"]*"'       | cut -d'"' -f4)
        A_ET=$(echo "$act"    | grep -o '"endDate":"[^"]*"'         | cut -d'"' -f4)

        # ★ 并行抓取 studyData + partInStat
        TMP_S="$SCRIPT_DIR/.iclass_s_${A_ID}"
        TMP_P="$SCRIPT_DIR/.iclass_p_${A_ID}"
        $CURL -H "token: $TOKEN" \
            "${BASE}/faceteach/sign/study/getStudyData?signId=$A_ID" > "$TMP_S" &
        $CURL -H "token: $TOKEN" \
            "${BASE}/faceteach/activity/partInStat?activityId=$A_ID" > "$TMP_P" &
        wait

        S_RES=$(cat "$TMP_S"); rm -f "$TMP_S"
        P_RES=$(cat "$TMP_P"); rm -f "$TMP_P"

        S_STATE=$(echo "$S_RES" | grep -o '"studySignState":[0-9]*' | cut -d':' -f2)
        S_TIME=$(echo "$S_RES"  | grep -o '"studyTime":[0-9]*'      | cut -d':' -f2)
        ATT_C=$(echo "$P_RES"   | grep -o '"attendCount":[0-9]*'    | cut -d':' -f2)
        ALL_C=$(echo "$P_RES"   | grep -o '"allCount":[0-9]*'       | cut -d':' -f2)

        case "$A_PAT" in 1) M="普通";; 2) M="手势";; 3) M="扫码";; *) M="未知";; esac
        [ "$A_TYPE" = "1" ] && T="签到" || T="签退"

        echo -e "   └─ [目标]: ${C_MAG}${M}-${T}${C_RES}"
        echo -e "      活动标题 : ${C_YLW}$A_TITLE${C_RES}"
        echo    "      活动 ID  : $A_ID"
        echo -e "      参与统计 : 已签 ${C_GRN}${ATT_C:-0}${C_RES} / 总计 ${ALL_C:-0}"
        echo    "      开始时间 : $A_ST"
        echo    "      结束时间 : ${A_ET:-"未结束"}"

        if [ -n "$A_ET" ]; then
            if [ "$S_STATE" = "1" ]; then
                echo -e "      当前状态 : ${C_RED}[活动已结束]${C_RES} - ${C_GRN}历史已完成 (${C_RES}$(date -d @${S_TIME:0:10} "+%Y-%m-%d %H:%M:%S")${C_GRN})${C_RES}"
            else
                echo -e "      当前状态 : ${C_RED}[活动已结束]${C_RES} - ${C_RED}缺勤 (未留下记录)${C_RES}"
            fi
        elif [ "$S_STATE" = "1" ]; then
            echo -e "      当前状态 : ${C_GRN}[已完成] (${C_RES}$(date -d @${S_TIME:0:10} "+%Y-%m-%d %H:%M:%S")${C_GRN})${C_RES}"
        else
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
            if [ "${PR#*'"code":200'}" != "$PR" ]; then
                echo -e "      当前状态 : ${C_GRN}[自动操作成功]${C_RES}"
                echo -e "${C_GRN}[成功]${C_RES} 课程: $C_NAME | 任务: $M-$T ($A_TITLE)" >> "$RESULT_LOG"
            else
                echo -e "      当前状态 : ${C_RED}-200 (执行失败)${C_RES}"
                echo -e "${C_RED}[失败]${C_RES} 课程: $C_NAME | 任务: $M-$T | 原因: $PR" >> "$RESULT_LOG"
            fi
        fi
    done
    echo "----------------------------------------------"
done

echo -e "\n${C_CYAN}********** [ 考勤执行结果汇总 ] **********${C_RES}"
[ -s "$RESULT_LOG" ] && cat "$RESULT_LOG" || echo "没有需要执行的新任务。"
echo -e "${C_CYAN}******************************************${C_RES}\n"
