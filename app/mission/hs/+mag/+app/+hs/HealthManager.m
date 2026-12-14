classdef HealthManager < mag.app.manage.HealthManager
% HEALTHMANAGER Health dashboard for HelioSwarm instruments.

    properties (Constant)
        SectionNames (1, 10) string = ["Gaps", "ADC Overrange Flags", ...
            "Saturation Flags", "Calibrated gains", "Delays", "Science Filter", ...
            "HKADC within limits", "TC errors", "IDPU errors", "Sync jitter"]
    end

    properties (SetAccess = private)
        DashboardLayout matlab.ui.container.GridLayout
        AnalyzeHealthButton matlab.ui.control.Button
        OverallSummaryField matlab.ui.control.EditField
        SectionsLayout matlab.ui.container.GridLayout
        SectionPanels (1, :) matlab.ui.container.Panel
        SectionSummaryFields (1, :) matlab.ui.control.EditField
        SectionDetailLabels (1, :) matlab.ui.control.Label
        SectionStatuses (1, :) mag.health.Status
        MessageLabel matlab.ui.control.Label
    end

    properties (Access = private)
        Model mag.app.Model {mustBeScalarOrEmpty}
    end

    methods

        function instantiate(this, parent)

            this.DashboardLayout = uigridlayout(parent, [3, 1]);
            this.DashboardLayout.RowHeight = {40, "fit", "1x"};

            header = uigridlayout(this.DashboardLayout, [1, 3]);
            header.Layout.Row = 1;
            header.ColumnWidth = {"fit", "1x", 140};
            header.Padding = [0, 0, 0, 0];

            this.AnalyzeHealthButton = uibutton(header, Text = "Analyse health", ...
                ButtonPushedFcn = @(~, ~) this.analyzeHealth());
            this.AnalyzeHealthButton.Layout.Column = 1;

            label = uilabel(header, Text = "Overall health:", HorizontalAlignment = "right");
            label.Layout.Column = 2;

            this.OverallSummaryField = uieditfield(header, "text", Editable = "off", ...
                HorizontalAlignment = "center");
            this.OverallSummaryField.Layout.Column = 3;

            this.MessageLabel = uilabel(this.DashboardLayout, WordWrap = "on");
            this.MessageLabel.Layout.Row = 2;

            this.SectionsLayout = uigridlayout(this.DashboardLayout, [numel(this.SectionNames), 1]);
            this.SectionsLayout.Layout.Row = 3;
            this.SectionsLayout.RowHeight = repmat({110}, 1, numel(this.SectionNames));
            this.SectionsLayout.Scrollable = "on";

            for idx = 1:numel(this.SectionNames)

                panel = uipanel(this.SectionsLayout, Title = this.SectionNames(idx));
                panel.Layout.Row = idx;
                this.SectionPanels(idx) = panel;

                layout = uigridlayout(panel, [2, 2]);
                layout.ColumnWidth = {"1x", 140};
                layout.RowHeight = {28, "1x"};

                label = uilabel(layout, Text = "Summary:", HorizontalAlignment = "right");
                label.Layout.Row = 1;
                label.Layout.Column = 1;

                field = uieditfield(layout, "text", Editable = "off", HorizontalAlignment = "center");
                field.Layout.Row = 1;
                field.Layout.Column = 2;
                this.SectionSummaryFields(idx) = field;

                detail = uilabel(layout, Text = "Health check not implemented yet.", WordWrap = "on");
                detail.Layout.Row = 2;
                detail.Layout.Column = [1, 2];
                this.SectionDetailLabels(idx) = detail;
            end

            this.reset();
        end

        function reset(this)

            this.SectionStatuses = repmat(mag.health.Status.Incomplete, 1, numel(this.SectionNames));
            this.updateSummaries();
            this.AnalyzeHealthButton.Enable = "off";
            this.MessageLabel.Text = "Load instrument data to analyse health. Health checks are not implemented yet.";
        end

        function analyzeHealth(this)

            if isempty(this.Model) || ~this.Model.HasAnalysis
                error("mag:app:NoAnalysis", "Load instrument data before analysing health.");
            end

            % Clear old results before running checks, so failures cannot
            % leave a previous successful summary on screen.
            this.reset();
            this.AnalyzeHealthButton.Enable = "on";
            this.SectionStatuses = this.evaluateChecks(this.Model.Analysis);
            this.updateSummaries();
            this.MessageLabel.Text = "Health analysis complete. Unavailable checks are reported as N/A.";
        end
    end

    methods (Access = protected)

        function modelChangedCallback(this, model, ~)

            this.Model = model;
            this.reset();

            if model.HasAnalysis
                this.AnalyzeHealthButton.Enable = "on";
                this.MessageLabel.Text = "Select Analyse health. Health checks are not implemented yet.";
            end
        end

        function statuses = evaluateChecks(this, ~)
        % EVALUATECHECKS Return one status per SectionNames entry. Future
        % checks use Pass, Fail or Incomplete; Borderline counts as an issue.

            statuses = repmat(mag.health.Status.Incomplete, 1, numel(this.SectionNames));
        end
    end

    methods (Access = private)

        function updateSummaries(this)

            for idx = 1:numel(this.SectionStatuses)
                this.SectionSummaryFields(idx).Value = this.getSummary(this.SectionStatuses(idx));
            end

            this.OverallSummaryField.Value = this.getSummary(this.SectionStatuses);
        end
    end

    methods (Static, Access = private)

        function summary = getSummary(statuses)

            if any(ismember(statuses, [mag.health.Status.Fail, mag.health.Status.Borderline]))
                summary = "Issues Found";
            elseif all(statuses == mag.health.Status.Pass)
                summary = "No Issues";
            else
                summary = "N/A";
            end
        end
    end
end
