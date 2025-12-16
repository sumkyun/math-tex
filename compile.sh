#!/bin/bash

# LaTeX to PDF 컴파일 스크립트
# 사용법: ./compile.sh [파일명.tex] [--keep-logs]
# 예: ./compile.sh example_paper.tex
# 예: ./compile.sh example_paper.tex --keep-logs

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 옵션 파싱
KEEP_LOGS=false
TEX_FILE=""

for arg in "$@"; do
    if [ "$arg" == "--keep-logs" ] || [ "$arg" == "-k" ]; then
        KEEP_LOGS=true
    elif [[ "$arg" == *.tex ]] || [[ ! "$arg" == --* ]]; then
        TEX_FILE="$arg"
    fi
done

# 파일명 결정
if [ -z "$TEX_FILE" ]; then
    TEX_FILE="example_paper.tex"
    echo -e "${YELLOW}파일명이 지정되지 않았습니다. 기본값: ${TEX_FILE}${NC}"
fi

# .tex 확장자 확인 및 추가
if [[ ! "$TEX_FILE" == *.tex ]]; then
    TEX_FILE="${TEX_FILE}.tex"
fi

# 파일 존재 확인
if [ ! -f "$TEX_FILE" ]; then
    echo -e "${RED}오류: ${TEX_FILE} 파일을 찾을 수 없습니다.${NC}"
    exit 1
fi

# 파일명에서 확장자 제거
BASE_NAME="${TEX_FILE%.tex}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}LaTeX → PDF 컴파일 시작${NC}"
echo -e "${GREEN}파일: ${TEX_FILE}${NC}"
echo -e "${GREEN}========================================${NC}"

# pdflatex 실행 함수
run_pdflatex() {
    local step=$1
    local description=$2
    echo -e "\n${BLUE}[${step}] ${description}${NC}"
    pdflatex -interaction=nonstopmode -halt-on-error "$TEX_FILE" > /dev/null 2>&1
    if [ $? -ne 0 ]; then
        echo -e "${RED}오류: pdflatex 컴파일 실패${NC}"
        echo -e "${YELLOW}상세 오류 메시지를 확인합니다...${NC}"
        pdflatex -interaction=nonstopmode "$TEX_FILE"
        exit 1
    fi
    echo -e "${GREEN}✓ 완료${NC}"
}

# 1단계: 첫 번째 pdflatex 실행
run_pdflatex "1/4" "첫 번째 pdflatex 실행"

# 2단계: BibTeX 실행 (bib 파일이 있는 경우)
if [ -f "${BASE_NAME}.bib" ]; then
    echo -e "\n${BLUE}[2/4] BibTeX 실행...${NC}"
    bibtex "$BASE_NAME" > /dev/null 2>&1
    if [ $? -ne 0 ]; then
        echo -e "${YELLOW}경고: BibTeX 실행 중 오류 발생 (계속 진행)${NC}"
        bibtex "$BASE_NAME"
    else
        echo -e "${GREEN}✓ 완료${NC}"
    fi
else
    echo -e "\n${BLUE}[2/4] BibTeX 건너뛰기 (${BASE_NAME}.bib 파일 없음)${NC}"
fi

# 3단계: 두 번째 pdflatex 실행 (참고문헌 반영)
run_pdflatex "3/4" "두 번째 pdflatex 실행 (참고문헌 반영)"

# 4단계: 세 번째 pdflatex 실행 (최종 참조 해결)
run_pdflatex "4/4" "세 번째 pdflatex 실행 (최종 참조 해결)"

# 중간 파일 정리
echo -e "\n${YELLOW}중간 파일 정리 중...${NC}"
if [ "$KEEP_LOGS" = true ]; then
    # 로그 파일은 유지하고 나머지만 삭제
    rm -f "${BASE_NAME}.aux" "${BASE_NAME}.bbl" "${BASE_NAME}.blg" "${BASE_NAME}.out" "${BASE_NAME}.toc" "${BASE_NAME}.synctex.gz" 2>/dev/null
    echo -e "${GREEN}중간 파일 정리 완료 (로그 파일 유지)${NC}"
else
    # 모든 중간 파일 삭제
    rm -f "${BASE_NAME}.aux" "${BASE_NAME}.bbl" "${BASE_NAME}.blg" "${BASE_NAME}.log" "${BASE_NAME}.out" "${BASE_NAME}.toc" "${BASE_NAME}.synctex.gz" 2>/dev/null
    echo -e "${GREEN}중간 파일 정리 완료${NC}"
fi

# 결과 확인
if [ -f "${BASE_NAME}.pdf" ]; then
    PDF_SIZE=$(du -h "${BASE_NAME}.pdf" | cut -f1)
    echo -e "\n${GREEN}========================================${NC}"
    echo -e "${GREEN}✓ 컴파일 성공!${NC}"
    echo -e "${GREEN}PDF 파일: ${BASE_NAME}.pdf${NC}"
    echo -e "${GREEN}파일 크기: ${PDF_SIZE}${NC}"
    echo -e "${GREEN}========================================${NC}"
    exit 0
else
    echo -e "\n${RED}오류: PDF 파일이 생성되지 않았습니다.${NC}"
    exit 1
fi
