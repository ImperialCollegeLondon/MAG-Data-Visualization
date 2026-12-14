classdef (TestTags = ["Unit", "Parallel"]) tHelioSwarmHealthManager < mag.test.case.ViewControllerTestCase
% THELIOSWARMHEALTHMANAGER Tests for the HelioSwarm health dashboard.

    properties (TestParameter)
        SummaryCase = {
            struct(Statuses = repmat(mag.health.Status.Pass, 1, 10), Expected = "no issues")
            struct(Statuses = [mag.health.Status.Fail, repmat(mag.health.Status.Pass, 1, 9)], Expected = "Issues found")
            struct(Statuses = [mag.health.Status.Borderline, repmat(mag.health.Status.Incomplete, 1, 9)], Expected = "Issues found")
            struct(Statuses = [mag.health.Status.Pass, repmat(mag.health.Status.Incomplete, 1, 9)], Expected = "N/A")
            struct(Statuses = repmat(mag.health.Status.Incomplete, 1, 10), Expected = "N/A")}
    end

    methods (Test)

        function instantiate(testCase)

            provider = mag.app.Provider(mag.meta.Mission.HelioSwarm);
            manager = provider.getHealthManager();
            testCase.assertClass(manager, "mag.app.hs.HealthManager");
            manager.instantiate(testCase.createTestPanel());

            expectedNames = ["Gaps", "ADC Overrange Flags", "Saturation Flags", ...
                "Calibrated gains", "Delays", "Science Filter", "HKADC within limits", ...
                "TC errors", "IDPU errors", "Sync jitter"];
            testCase.verifyEqual(string({manager.SectionPanels.Title}), expectedNames);
            testCase.verifyEqual(manager.SectionsLayout.Scrollable, matlab.lang.OnOffSwitchState.on);
            testCase.verifyEqual(manager.OverallSummaryField.Value, 'N/A');
            testCase.verifyEqual(string({manager.SectionSummaryFields.Value}), repmat("N/A", 1, 10));
            testCase.verifyEqual(manager.OverallSummaryField.Editable, matlab.lang.OnOffSwitchState.off);
            testCase.verifyEqual([manager.SectionSummaryFields.Editable], repmat(matlab.lang.OnOffSwitchState.off, 1, 10));
            testCase.verifyEqual(manager.AnalyzeHealthButton.Enable, matlab.lang.OnOffSwitchState.off);
            testCase.verifyError(@() manager.analyzeHealth(), "mag:app:NoAnalysis");
        end

        function otherMissionsKeepSharedManager(testCase)

            missions = enumeration("mag.meta.Mission");

            for mission = missions'

                if mission == mag.meta.Mission.HelioSwarm
                    continue;
                end

                provider = mag.app.Provider(mission);
                testCase.verifyClass(provider.getHealthManager(), "mag.app.manage.HealthManager");
            end
        end

        function placeholderChecksRemainUnavailable(testCase)

            manager = mag.app.hs.HealthManager();
            model = testCase.loadAnalysis(manager);

            testCase.verifyEqual(manager.AnalyzeHealthButton.Enable, matlab.lang.OnOffSwitchState.on);
            testCase.verifyEqual(manager.OverallSummaryField.Value, 'N/A');

            callback = manager.AnalyzeHealthButton.ButtonPushedFcn;
            callback(manager.AnalyzeHealthButton, []);

            testCase.verifyEqual(manager.SectionStatuses, repmat(mag.health.Status.Incomplete, 1, 10));
            testCase.verifyEqual(string({manager.SectionSummaryFields.Value}), repmat("N/A", 1, 10));
            testCase.verifyEqual(manager.OverallSummaryField.Value, 'N/A');

            model.reset();
            testCase.verifyEqual(manager.AnalyzeHealthButton.Enable, matlab.lang.OnOffSwitchState.off);
        end

        function summarizeAndReset(testCase, SummaryCase)

            manager = mag.test.app.HealthManager();
            model = testCase.loadAnalysis(manager);
            manager.Statuses = SummaryCase.Statuses;

            manager.analyzeHealth();

            testCase.verifySameHandle(manager.EvaluatedAnalysis, model.Analysis);
            testCase.verifyEqual(manager.OverallSummaryField.Value, char(SummaryCase.Expected));

            expected = repmat("N/A", 1, 10);
            expected(SummaryCase.Statuses == mag.health.Status.Pass) = "no issues";
            expected(ismember(SummaryCase.Statuses, [mag.health.Status.Fail, mag.health.Status.Borderline])) = "Issues found";
            testCase.verifyEqual(string({manager.SectionSummaryFields.Value}), expected);

            % A changed analysis must invalidate manually requested health results.
            model.notify("ModelChanged");
            testCase.verifyEqual(manager.OverallSummaryField.Value, 'N/A');
            testCase.verifyEqual(string({manager.SectionSummaryFields.Value}), repmat("N/A", 1, 10));
            testCase.verifyEqual(manager.AnalyzeHealthButton.Enable, matlab.lang.OnOffSwitchState.on);

            model.reset();
            testCase.verifyEqual(manager.OverallSummaryField.Value, 'N/A');
            testCase.verifyEqual(manager.AnalyzeHealthButton.Enable, matlab.lang.OnOffSwitchState.off);
        end
    end

    methods (Access = private)

        function model = loadAnalysis(testCase, manager)

            manager.instantiate(testCase.createTestPanel());
            model = mag.app.Model(mag.meta.Mission.HelioSwarm);
            manager.subscribe(model);
            location = fullfile(fileparts(mfilename("fullpath")), "..", "..", "system", "test_data", "hs", "single_file");
            model.analyze({"Location", location, "DecodeBinaryFiles", false});
        end
    end
end
