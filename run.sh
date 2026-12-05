#!/bin/bash

set -e

YML_PATH="module-api/src/main/resources/application-local.yml"
BACKUP_PATH="module-api/src/main/resources/application-local.yml.bak"

# 스크립트 종료(성공/실패 무관) 시 원본 파일 자동 복구
cleanup() {
  if [ -f "$BACKUP_PATH" ]; then
    mv "$BACKUP_PATH" "$YML_PATH"
    echo "원본 application-local.yml 복구 완료"
  fi
}
trap cleanup EXIT

echo "=========================================="
echo "0. 기존 실행 중인 Spring Boot 앱 종료..."
echo "=========================================="
# 실행 중인 프로세스가 없어도(종료 코드 1) set -e로 중단되지 않도록 || true 추가
pkill -f module-api || true
sleep 1

echo "=========================================="
echo "1. application-local.yml 임시 치환 및 빌드 시작..."
echo "=========================================="

# 1. 원본 백업
cp "$YML_PATH" "$BACKUP_PATH"

# 2. {{...}} 플레이스홀더 및 ddl-auto 치환
sed -i 's/{{HOST}}/localhost/g' "$YML_PATH"
sed -i 's/{{PORT}}/3306/g' "$YML_PATH"
sed -i 's/{{DATABASE_NAME}}/multimodule_db/g' "$YML_PATH"
sed -i 's/{{USER_NAME}}/root/g' "$YML_PATH"
sed -i 's/{{PASSWORD}}/root/g' "$YML_PATH"
sed -i 's/ddl-auto: none/ddl-auto: update/g' "$YML_PATH"

# 3. 멀티모듈 빌드 (치환된 설정이 JAR 내부에 포함됨)
chmod +x ./gradlew
./gradlew clean :module-api:bootJar -x test

# 4. 빌드 완료 즉시 원본 복구
cleanup

echo "=========================================="
echo "2. Spring Boot 앱 실행..."
echo "=========================================="
java -jar -Dspring.profiles.active=local module-api/build/libs/module-api-0.0.1-SNAPSHOT.jar
