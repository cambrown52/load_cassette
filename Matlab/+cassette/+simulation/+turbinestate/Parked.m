classdef Parked< cassette.simulation.turbinestate.BaseState
    %OPERATION Summary of this class goes here
    %   Detailed explanation goes here

    properties (Hidden)
        default_parkedpitchangle = 90
    end


    methods

        function obj = Parked(yaw,parkedpitchangle)
            arguments
                yaw
                parkedpitchangle (1,1) double =NaN
            end
            obj@cassette.simulation.turbinestate.BaseState(yaw,parkedpitchangle)
        end
    end
    methods

        function to_bladed(obj,template)
            arguments
                obj
                template cassette.templates.BladedTemplate
            end
            % set turbine state to operational in both places in IN file
            template.replaceProperty("CALCN",15)

            index_runconfig=template.findLine("<RunConfiguration>",method="contains");
            template.replaceXMLProperty("Calculation",15,after_index=index_runconfig)

            % set yaw error
            template.replaceProperty("INIMD",obj.yaw*pi/180)

            % set idling pitch angle
            if ~isempty(obj.pitchangle)
                template.replaceProperty("PARKPITCH",obj.pitchangle*pi/180)
                % error('Varying from default idling pitch angle is not yet implemented for Bladed.')
            end
        end
        function to_gtsim(obj,template)
            template.data{"controller"}{"control_status"}="parked";
            template.data{"controller"}{"type"}="NoController";
            template.data{"system"}{"initial"}{"yaw0"}=obj.yaw*pi/180;
            if ~isempty(obj.pitchangle)
                template.data{"system"}{"initial"}{"pitch0"}=[1,1,1]*obj.pitchangle*pi/180;
            else
                template.data{"system"}{"initial"}{"pitch0"}=[1,1,1]*obj.default_parkedpitchangle*pi/180;
            end
            template.data{"system"}{"initial"}{"rotor_speed0"}=0;

        end
        function to_orcaflex(obj,template)
            wtg=template.ofxturbine;
            template.ofxnacelle.InitialRotation3=obj.yaw;
            wtg.GeneratorMode="Specified torque";
            wtg.GeneratorTorqueController=0;
            wtg.GeneratorMode="Specified rotation";
            wtg.GeneratorMotionController=0;
            wtg.PitchController="(none)";
            wtg.PitchControlMode='Common';
            if ~isempty(obj.pitchangle)
                wtg.InitialPitch(1)=obj.pitchangle;
            else
                wtg.InitialPitch(1)=obj.default_parkedpitchangle;
            end
            wtg.DOFsSolvedIn="Inertial frame";
            template.ofxturbine.IncludedInduction="None";

        end
    end
end