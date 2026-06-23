// =====================================================
// DCX(488) / BrdU(647) Double Positive Cell Counter
// slice 1 = DAPI, slice 2 = DCX, slice 3 = BrdU
// =====================================================

dir = getDirectory("Choose Folder");
list = getFileList(dir);
setBatchMode(true);
run("Clear Results");

// ---- 분석 파라미터 (필요시 조정) ----
minSize = 50;       // 최소 cell 크기 (pixel^2). 픽셀 calibration 따라 조정
maxSize = "Infinity";
useWatershed = true; // 세포가 뭉쳐있으면 true 권장

row = 0;

for (i = 0; i < list.length; i++) {
    if (endsWith(list[i], ".tif") || endsWith(list[i], ".tiff")) {

        open(dir + list[i]);
        baseTitle = getTitle();

        Stack.getDimensions(width, height, channels, slices, frames);

        // -----------------------
        // DCX (slice 2) 마스크 생성
        // -----------------------
        run("Duplicate...", "title=dcx duplicate slices=2");
        selectWindow("dcx");
        run("8-bit"); // threshold 안정성을 위해 8-bit 변환
        setAutoThreshold("Default dark"); // 형광 이미지는 보통 dark background
        // 임계값이 비어있는 경우(완전 black) 대비
        getThreshold(loT, hiT);
        if (loT == -1) {
            setThreshold(1, 255);
        }
        run("Convert to Mask");
        if (useWatershed) run("Watershed");

        // DCX 단독 cell count
        run("Set Measurements...", "area centroid redirect=None decimal=2");
        run("Analyze Particles...", "size=" + minSize + "-" + maxSize + " show=Nothing clear add");
        dcx_count = nResults;

        // DCX mask 보관 (AND 연산용) - 이름 변경해서 보존
        rename("dcx_mask");

        // -----------------------
        // BrdU (slice 3) 마스크 생성
        // -----------------------
        selectWindow(baseTitle);
        run("Duplicate...", "title=brdu duplicate slices=3");
        selectWindow("brdu");
        run("8-bit");
        setAutoThreshold("Default dark");
        getThreshold(loT2, hiT2);
        if (loT2 == -1) {
            setThreshold(1, 255);
        }
        run("Convert to Mask");
        if (useWatershed) run("Watershed");

        run("Clear Results");
        run("Analyze Particles...", "size=" + minSize + "-" + maxSize + " show=Nothing clear add");
        brdu_count = nResults;

        rename("brdu_mask");

        // -----------------------
        // Double positive (AND) -> cell count
        // -----------------------
        imageCalculator("AND create", "dcx_mask", "brdu_mask");
        selectWindow("Result of dcx_mask");
        // AND 결과는 이미 binary mask이므로 바로 입자(세포) 카운트
        run("Clear Results");
        run("Analyze Particles...", "size=" + minSize + "-" + maxSize + " show=Nothing clear add");
        double_count = nResults;

        // -----------------------
        // 정리 및 결과 저장
        // -----------------------
        close("*");
        run("Clear Results");

        setResult("Image", row, list[i]);
        setResult("DCX+_cellcount", row, dcx_count);
        setResult("BrdU+_cellcount", row, brdu_count);
        setResult("Double+_cellcount", row, double_count);
        row++;
        updateResults();
    }
}

// 결과창 표시 + 저장
updateResults();
setBatchMode(false);
saveAs("Results", dir + "Summary_Result.csv");
print("완료!");
