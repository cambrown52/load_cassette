classdef OrcaFlexTemplate < cassette.templates.Template
    %ORCAFLEXTEMPLATE Summary of this class goes here
    %   Detailed explanation goes here
    properties
        ofxmodel
        outputtype (1,1) string {mustBeMember(outputtype,["yml","dat"])}="yml";
    end
    properties (Dependent)
        ofxturbine
        ofxnacelle
        ofxcontroller
        rotor_diameter
    end
    properties (SetAccess=private)
        hub_height
        ofxinstance
        ofxtoken
        ofxdata
    end
    methods
        function obj=OrcaFlexTemplate(file,name)
            arguments
                file (1,1) string {mustBeFile}
                name (1,1) string =string(missing)
            end
            obj@cassette.templates.Template(file,name)
            
            obj.ofxinstance=cassette.Utils.OrcaFlex.OrcaFlexInstanceCoordinator();
            obj.load_ofxdata()

        end
        function load_ofxdata(obj)
            [token,model]=obj.ofxinstance.acquire();
            model.NewVariationModel(obj.file);
            obj.ofxdata=model.SaveDataMem();
            obj.ofxinstance.release(token)
        end
        function save_ofxdata(obj)
            obj.ofxdata=obj.ofxmodel.SaveDataMem();
        end
        
        function open_ofxmodel(obj)
            [token,model]=obj.ofxinstance.acquire();
            
            model.LoadDataMem(obj.ofxdata);
            obj.ofxmodel=model;
            obj.ofxtoken=token;
        end
        function close_ofxmodel(obj)
            obj.ofxinstance.release(obj.ofxtoken)
            obj.ofxmodel=[];
            obj.ofxtoken=[];
        end
        % function m=get.ofxmodel(obj)
        %     if isempty(obj.ofxmodel)
        %         m=ofxModel();
        %         m.NewVariationModel(obj.file);
        %         obj.ofxmodel=m;
        %     else
        %         m=obj.ofxmodel;
        %     end
        % end
        function new_obj = new_case(obj,name,folder)
            arguments
                obj
                name (1,1) string
                folder (1,1) string
            end
            new_obj=copy(obj);
            new_obj.name=name;
            new_obj.file=fullfile(folder,name+"."+obj.outputtype );
        end


        function write_(obj)
            arguments
                obj (1,1) cassette.templates.OrcaFlexTemplate
            end
            % write contents into file
            obj.open_ofxmodel()
            obj.ofxmodel.SaveData(obj.file)
            obj.close_ofxmodel()
        end
        function result=merge(template,simulation,outputfolder)

            result=template.new_case(simulation.name,outputfolder);
            
            result.open_ofxmodel()

            % replace various properties
            I=length(simulation.conditions);
            for i=1:I
                simulation.conditions(i).to_orcaflex(result)
            end

            % set turbine state
            simulation.turbinestate.to_orcaflex(result)

            % set turbulence block
            simulation.wind.to_orcaflex(result)

            if isa(simulation,"cassette.simulation.OffshoreCase")
                simulation.wave.to_orcaflex(result)
                simulation.current.to_orcaflex(result)
            end

            result.metadata=simulation.to_struct();

            result.save_ofxdata()
            result.close_ofxmodel()
            
        end
        function wtg=get.ofxturbine(obj)
            obj=obj.ofxmodel.objects;
            obj_type=cellfun(@(obj)obj.type,obj);
            wtg=obj(obj_type==ofx.otTurbine);
            if length(wtg)>1
                error("too many turbines found in model")
            else
                wtg=wtg{1};
            end
        end
        function con=get.ofxcontroller(obj)
            obj=obj.ofxmodel.objects;
            obj_type=cellfun(@(obj)obj.type,obj);
            con=obj(obj_type==ofx.otExternalFunction);
            if length(con)>1
                error("too many external functions found in model. Uncertain which one is the external controller.")
            else
                con=con{1};
            end
        end
        function nac=get.ofxnacelle(obj)
            nac=obj.ofxmodel(obj.ofxturbine.Connection);
        end
        function D=get.rotor_diameter(obj)
            wtg=obj.ofxturbine;
            D=2*(wtg.HubRadius+max(wtg.BladeSectionCumulativeLength));
        end
        function hh=get.hub_height(obj)
            if isempty(obj.hub_height)
  
                %create object method
                hub=obj.ofxmodel.CreateObject(ofx.otConstraint,"hub_center");
                hub.Connection=obj.ofxturbine.Name;
                hub.InFrameInitialX=0;
                hub.InFrameInitialY=0;
                hub.InFrameInitialZ=0;
                hub.Connection="Fixed";
                hh=hub.InFrameInitialZ;
                obj.ofxmodel.DestroyObject(hub);

                obj.hub_height=hh;
            else
                hh=obj.hub_height;
            end


        end
    end

    % methods (Static)
    %     function obj=default()
    %         [mfiledir,~,~]=fileparts(mfilename);
    %         obj=cassette.templates.OrcaFlexTemplate(fullfile(mfiledir,"OrcaFlexDefault.yml"));
    %     end
    % end
end