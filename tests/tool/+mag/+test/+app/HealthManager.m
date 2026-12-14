classdef HealthManager < mag.app.hs.HealthManager
% HEALTHMANAGER Test double supplying health statuses without real checks.

    properties
        Statuses (1, 10) mag.health.Status = repmat(mag.health.Status.Incomplete, 1, 10)
        EvaluatedAnalysis
    end

    methods (Access = protected)

        function statuses = evaluateChecks(this, analysis)

            this.EvaluatedAnalysis = analysis;
            statuses = this.Statuses;
        end
    end
end
