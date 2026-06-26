// =====================================================
// Bio-Formats Split Channels 옵션 전용 
// BrdU(647) = C=1 / DCX(488) = C=2 Double Positive Counter
// =====================================================

dir = getDirectory("Choose Folder");
list = getFileList(dir);

setBatchMode(false); 

// [수정] 표준 Results 창 대신, 깨끗한 커스텀 요약 테이블을 정의합니다.
tableTitle = "Summary_Results_Table";
if (isOpen(tableTitle)) {
    selectWindow(tableTitle);
    run("Close");
}
Table.create(tableTitle);

// ---- 분석 파라미터 ----
minSize = 50;        
maxSize = "Infinity";
useWatershed = true;   
saveMaskImages = true; 

if (saveMaskImages) {
    maskDir = dir + "_masks" + File.separator;
    if (!File.exists(maskDir)) {
        File.makeDirectory(maskDir);
    }
}

// ---- 고정 threshold 저장용 변수 ----
brduThreshMin = -1; brduThreshMax = -1;
dcxThreshMin = -1;  dcxThreshMax = -1;

row = 0;

for (i = 0; i < list.length; i++) {
    if (endsWith(list[i], "/")) continue; 

    lowerName = toLowerCase(list[i]);

    if ((endsWith(lowerName, ".tif") || endsWith(lowerName, ".tiff")) && 
        (indexOf(lowerName, "_mask") == -1) && 
        (indexOf(lowerName, "summary_result") == -1)) {

        isFirstImage = (brduThreshMin == -1); 

        // 1. 파일 열기 (Bio-Formats Split 적용)
        open(dir + list[i]);
        
        baseName = list[i];
        
        // [수정] Bio-Formats Split 채널 이름 규칙 반영 (0부터 시작)
        // 1번 채널(첫번째) = C=0 / 2번 채널(두번째) = C=1 / 3번 채널(세번째) = C=2
        brduWindow = baseName + " - C=0"; // BrdU (647) -> 실제 첫 번째 채널
        dcxWindow  = baseName + " - C=1"; // DCX (488)  -> 실제 두 번째 채널

        if (!isOpen(brduWindow) && isOpen(baseName + " - C=0")) {
            brduWindow = baseName + " - C=0";
            dcxWindow = baseName + " - C=1";
        }

        shortName = File.getNameWithoutExtension(list[i]);

        // -----------------------
        // BrdU (Channel 1) 마스크 생성
        // -----------------------
        if (!isOpen(brduWindow)) {
            print("창을 찾을 수 없음: " + brduWindow);
            close("*");
            continue;
        }
        
        selectWindow(brduWindow);
        run("Duplicate...", "title=brdu"); 
        run("8-bit");

        if (isFirstImage) {
            setAutoThreshold("Default dark");
            getThreshold(loT, hiT);
            if (loT == -1) setThreshold(1, 255);

            run("Threshold...");
            waitForUser(
                "BrdU Threshold 설정 (첫 이미지에서만 표시)",
                "BrdU 세포 영역이 잘 잡히도록 Threshold를 조정한 뒤\n" +
                "Apply는 누르지 말고 OK만 누르세요."
            );
            getThreshold(brduThreshMin, brduThreshMax);
            if (isOpen("Threshold")) { selectWindow("Threshold"); run("Close"); }
        } else {
            setThreshold(brduThreshMin, brduThreshMax);
        }

        run("Convert to Mask");
        if (useWatershed) run("Watershed");
        if (isFirstImage) waitForUser("BrdU Mask 확인", "BrdU mask 분리 확인 후 OK.");

        if (saveMaskImages) {
            saveAs("Tiff", maskDir + shortName + "_BrdU_mask.tif");
            rename("brdu_mask");
        } else {
            rename("brdu_mask");
        }
        
        // [수정] 테이블 꼬임 방지를 위해 무조건 메인 Results창을 비우고 개수만 카운트
        run("Set Measurements...", "area redirect=None decimal=2");
        run("Clear Results");
        run("Analyze Particles...", "size=" + minSize + "-" + maxSize + " show=Nothing clear");
        brdu_count = nResults;

        // -----------------------
        // DCX (Channel 2) 마스크 생성
        // -----------------------
        if (!isOpen(dcxWindow)) {
            print("창을 찾을 수 없음: " + dcxWindow);
            close("*");
            continue;
        }

        selectWindow(dcxWindow);
        run("Duplicate...", "title=dcx");
        run("8-bit");

        if (isFirstImage) {
            setAutoThreshold("Default dark");
            getThreshold(loT2, hiT2);
            if (loT2 == -1) setThreshold(1, 255);

            run("Threshold...");
            waitForUser(
                "DCX Threshold 설정 (첫 이미지에서만 표시)",
                "DCX 세포 영역이 잘 잡히도록 Threshold를 조정한 뒤 OK만 누르세요."
            );
            getThreshold(dcxThreshMin, dcxThreshMax);
            if (isOpen("Threshold")) { selectWindow("Threshold"); run("Close"); }
        } else {
            setThreshold(dcxThreshMin, dcxThreshMax);
        }

        run("Convert to Mask");
        if (useWatershed) run("Watershed");
        if (isFirstImage) waitForUser("DCX Mask 확인", "DCX mask 확인 후 OK.");

        if (saveMaskImages) {
            saveAs("Tiff", maskDir + shortName + "_DCX_mask.tif");
            rename("dcx_mask");
        } else {
            rename("dcx_mask");
        }

        run("Clear Results");
        run("Analyze Particles...", "size=" + minSize + "-" + maxSize + " show=Nothing clear");
        dcx_count = nResults;

        // -----------------------
        // Double positive (AND)
        // -----------------------
        imageCalculator("AND create", "brdu_mask", "dcx_mask");
        selectWindow("Result of brdu_mask");

        if (isFirstImage) waitForUser("Double Positive 확인", "BrdU + DCX 겹침 확인 후 OK.");

        if (saveMaskImages) {
            saveAs("Tiff", maskDir + shortName + "_Double_mask.tif");
        }

        run("Clear Results");
        run("Analyze Particles...", "size=" + minSize + "-" + maxSize + " show=Nothing clear");
        double_count = nResults;

        // -----------------------
        // 정리 및 커스텀 결과 테이블에 순차 누적 기록
        // -----------------------
        close("*"); 
        
        // [핵심 수정] 별도의 커스텀 테이블 명시 지정하여 행(row) 누적
        Table.set("Image", row, list[i], tableTitle);
        Table.set("BrdU+_cellcount", row, brdu_count, tableTitle);
        Table.set("DCX+_cellcount", row, dcx_count, tableTitle);
        Table.set("Double+_cellcount", row, double_count, tableTitle);
        Table.update(tableTitle);
        row++;

        if (isFirstImage) {
            setBatchMode(true); // 첫 이미지 이후 자동 모드 전환
        }
    }
}

setBatchMode(false);

// [수정] 전용 커스텀 테이블 활성화 후 CSV 저장
if (isOpen(tableTitle)) {
    selectWindow(tableTitle);
    Table.save(dir + "Summary_Result.csv");
}

showMessage("Batch 완료", "불필요한 데이터 제거 완료!\n결과 저장 완료:\n" + dir + "Summary_Result.csv");