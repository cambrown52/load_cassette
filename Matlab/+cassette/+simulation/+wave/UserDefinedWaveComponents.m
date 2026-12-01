classdef UserDefinedWaveComponents < cassette.simulation.wave.IrregularWaves
    %UNTITLED undefined
    %   undefined

    properties
        data
        timeorigin=0
    end
    properties (Dependent)
        Hs
        direction
        name
        description
    end

    methods
        function obj = UserDefinedWaveComponents(frequency,amplitude,direction,phase)
            arguments
                frequency (:,1) double
                amplitude (:,1) double
                direction (:,1) double
                phase (:,1) double
            end
            data=table(frequency,amplitude,direction,phase);
            obj.data = data;
        end

        function to_orcaflex(obj,template,inargs)
            arguments
                obj
                template
                inargs.WaveTrainNumber (1,1) double {mustBePositive,mustBeInteger} =1;
            end
            env=template.ofxmodel.environment;
            env.NumberOfWaveTrains=inargs.WaveTrainNumber;
            env.SelectedWaveIndex =inargs.WaveTrainNumber;


            env.WaveType='User specified components';
            if length(unique(obj.data.direction))~=1
                error("to_orcaflex currently does not support user defined wave spectra with mixed directions")
            end
            
            env.WaveDirection=obj.direction;
            env.WaveNumberOfUserSpecifiedComponents=height(obj.data);
            
            env.WaveUserSpecifiedComponentFrequency=obj.data.frequency;
            env.WaveUserSpecifiedComponentAmplitude=obj.data.amplitude;
            env.WaveUserSpecifiedComponentPhaseLag=(-180/pi)*obj.data.phase;

            env.WaveTimeOrigin=obj.timeorigin;

            env.WaveKinematicsCutoffDepth=env.SeabedOriginDepth-2;
        end

        function to_bladed(obj,template)
            folder=fileparts(template.file);
            seafile=fullfile(folder,obj.name+".SEA");

            % determine filename
            if ~exist(folder,'dir')
                mkdir(folder)
            end


            % write spectrum to file
            cassette.Utils.Bladed.write_irregular_seafile(seafile,obj.data.frequency,obj.data.amplitude,obj.data.direction,obj.data.phase,...
                "description",obj.description)

            template.replaceXMLProperty("SpectrumFilePath",seafile);
        end

    end
    methods
        function Hm0=get.Hs(obj)
            m0=sum(0.5*obj.data.amplitude.^2);
            Hm0=4*sqrt(m0);
        end
        function dir=get.direction(obj)
            dir=mode(obj.data.direction);
        end
        function n=get.name(obj)
            n=sprintf("UserDef_Hs%02.1fm_dir%03.0fdeg",obj.Hs,obj.direction);
        end
        function d=get.description(obj)
            d=sprintf("User Defined Wave Components Hs=%.1fm direction=%.0fdeg",obj.Hs,obj.direction);
        end
        function [eta]=getEta(obj,t)
            arguments
                obj 
                t (:,1) double
            end
            eta_i=obj.data.amplitude'.*cos(2*pi*obj.data.frequency'.*(t-obj.timeorigin)+obj.data.phase');
            eta=sum(eta_i,2);
        end
        function plotEta(obj,inargs)
            arguments
                obj
                inargs.t (:,1) double =(0:0.1:100)';
            end
            eta=obj.getEta(inargs.t);
            figure
            hold on
            grid on
            plot(inargs.t,eta)
            xlabel("Time [s]")
            ylabel("Wave Elevation /eta [m]")
            title(obj.description)

        end

        function plotAmplitudeSpectrum(obj)

            figure
            stem(obj.data.frequency,obj.data.amplitude)
            xlabel("Frequency [Hz]")
            ylabel("Amplitude Spectrum [m]")
            title(obj.description)
        end
    end
end