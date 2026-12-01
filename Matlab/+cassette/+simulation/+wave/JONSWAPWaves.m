classdef JONSWAPWaves < cassette.simulation.wave.IrregularWaves
    %REGULARWAVES Summary of this class goes here
    %   Detailed explanation goes here

    properties
        Hs
        Tp
        gamma
        direction
        waveseed
        numberofcomponents
        
        minimum_freq = 0.05
        maximum_freq = 0.50
    end
    properties (Dependent)
        description
        name
    end

    methods
        function obj = JONSWAPWaves(Hs,Tp,direction,inargs)
            arguments
                Hs (1,1) double {mustBePositive}
                Tp (1,1) double {mustBePositive}
                direction (1,1) double =0
                inargs.gamma (1,1) double = NaN
                inargs.waveseed (1,1) int32 = 1
                inargs.numberofcomponents (1,1) double = NaN
                inargs.minimum_freq (1,1) double = NaN
                inargs.maximum_freq (1,1) double = NaN
            end
                
            obj.Hs = Hs;
            obj.Tp = Tp;
            obj.direction = direction;
            if ~isnan(inargs.gamma)
                obj.gamma=inargs.gamma;
            end
            obj.waveseed = inargs.waveseed;
            if ~isnan(inargs.numberofcomponents)
                obj.numberofcomponents=inargs.numberofcomponents;
            end
            if ~isnan(inargs.minimum_freq)
                obj.minimum_freq=inargs.minimum_freq;
            end
            if ~isnan(inargs.maximum_freq)
                obj.maximum_freq=inargs.maximum_freq;
            end

        end
        function g=get.gamma(obj)
            if ~isempty(obj.gamma)
                g=obj.gamma;
            else
                x=obj.Tp/sqrt(obj.Hs);
                if x<=3.6
                    g=5;
                elseif 5<x
                    g=1;
                else
                    g=exp(5.75-1.15*x);
                end
            end
        end

        % function n=get.name(obj)
        %     n=sprintf("H%02.1fm_T%02.0s_dir%03.0fdeg",obj.Hs,obj.Tp,obj.direction);
        % end

        function to_orcaflex(obj,template,inargs)
            arguments
                obj
                template
                inargs.WaveTrainNumber (1,1) double {mustBePositive,mustBeInteger} =1;
            end
            env=template.ofxmodel.environment;
            env.NumberOfWaveTrains=inargs.WaveTrainNumber;
            env.SelectedWaveIndex =inargs.WaveTrainNumber;


            env.WaveType='JONSWAP';
            env.WaveJONSWAPParameters='Partially specified';
            env.WaveDirection=obj.direction;
            env.WaveHs=obj.Hs;
            env.WaveGamma=obj.gamma;
            env.WaveTp=obj.Tp;
            env.UserSpecifiedRandomWaveSeeds='Yes';
            env.WaveSeed=obj.waveseed;
            
            if ~isempty(obj.numberofcomponents)
                env.WaveNumberOfComponents=obj.numberofcomponents;
            end
            env.WaveKinematicsCutoffDepth=env.SeabedOriginDepth-2;
        end

        function to_bladed(obj,template)
            folder=fileparts(template.file);
            seafile=fullfile(folder,obj.name+".SEA");

            % determine filename
            if ~exist(folder,'dir')
                mkdir(folder)
            end

            % calculate spectrum
            components=obj.getWaveComponents();

            % write spectrum to file
            cassette.Utils.Bladed.write_irregular_seafile(seafile,components.freq,components.amp,components.direction_vec,components.phase,...
                "description",obj.description,...
                "seed",obj.waveseed...
                )

            template.replaceXMLProperty("SpectrumFilePath",seafile);
        end
        


    end
    methods
        function n=get.name(obj)
            n=sprintf("JONSWAP_Hs%02.1fm_Tp%03.1f_dir%03.0fdeg_Sd%03.0f",obj.Hs,obj.Tp,obj.direction,obj.waveseed);
        end
        function d=get.description(obj)
            d=sprintf("JONSWAP Hs=%.1fm Tp=%.2fs gamma=%f direction=%.0fdeg seed=%i",obj.Hs,obj.Tp,obj.gamma,obj.direction,obj.waveseed);
        end
        function N=getNumberOfComponents(obj)
            if isempty(obj.numberofcomponents)
                duration=3*3600;%3hrs
                df=1/duration;
                N=(obj.maximum_freq-obj.minimum_freq)/df+1;

            else
                N=obj.numberofcomponents;
            end
        end
        function S=getSpectrum(obj,f)
            arguments
                obj
                f (:,1) double
            end


            omega=2*pi*f;
            gamma=obj.gamma;

            alpha=5.061*obj.Hs^2/obj.Tp^4*(1-0.287*log(gamma));
            beta=1.25;
            g=9.81;

            omega_p=2*pi/obj.Tp;

            sigma_a=0.07;
            sigma_b=0.09;
            sigma=ones(size(f))*sigma_a;
            sigma(omega>omega_p)=sigma_b;

            S=(alpha*g^2)./omega.^5.*exp(-beta.*(omega_p./omega).^4).*gamma.^(exp( -((omega./omega_p-1).^2./(2.*sigma.^2)) ));

        end
        function components=getWaveComponents(obj)
            % calculate spectrum
            N=obj.getNumberOfComponents();

            freq=linspace(obj.minimum_freq,obj.maximum_freq,N)';
            S_eta=obj.getSpectrum(freq);

            df=mode(diff(freq));
            duration=1/df;
            if duration<600
                warning("Wave Train has short duration of only %fs. Increase number of components to increase duration.",duration)
            end
            dw=2*pi*df;
            amp=sqrt(2*dw.*S_eta);
            N=length(freq);
            direction_vec=ones(N,1)*obj.direction;
            rng(obj.waveseed);
            phase=2*pi*(rand(N,1)-0.5);
            components=table(freq,amp,direction_vec,phase);
        end
        function plotSpectrum(obj)
            N=obj.getNumberOfComponents();
            f=linspace(obj.minimum_freq,obj.maximum_freq,N);
            S=obj.getSpectrum(f);

            figure
            plot(f,S)
            xlabel("Frequency [Hz]")
            ylabel("Spectrum [m^2/Hz]")
            title(obj.description)
        end
    end
end