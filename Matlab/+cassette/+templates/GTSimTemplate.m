classdef GTSimTemplate < cassette.templates.Template
    %GTSIMTEMPLATE Summary of this class goes here

    properties
        data
        outputtype (1,1) string {mustBeMember(outputtype,["json","gt.json"])}="gt.json";
    end

    properties (Dependent)
        jsondata
    end

    methods
        function obj = GTSimTemplate(file,name)
            arguments
                file (1,1) string
                name (1,1) string =string(missing)
            end
            obj@cassette.templates.Template(file,name)
            
            obj.data=readdictionary(file);

        end

        function new_obj = new_case(obj,name,folder)
            arguments
                obj
                name (1,1) string
                folder (1,1) string
            end

            new_obj=copy(obj);
            new_obj.name=name;
            new_obj.file=fullfile(folder,name,name+"."+obj.outputtype );
            

        end
        function d=get.jsondata(obj)
            d=jsonencode(obj.data,PrettyPrint=true);
        end

        function write_(obj)
            arguments
                obj (1,1) cassette.templates.GTSimTemplate
            end
            writedictionary(obj.data,obj.file,"FileType","json","PrettyPrint",true,"PreserveInfAndNaN",false)
        end

        function result=merge(template,simulation,outputfolder)

            result=template.new_case(simulation.name,outputfolder);

            % add path
            result.data{"output"}{"output_path"}=fullfile(outputfolder,simulation.name);
            result.data{"output"}{"prefix_name"}=simulation.name;

            % replace various properties
            I=length(simulation.conditions);
            for i=1:I
                simulation.conditions(i).to_gtsim(result)
            end

            % set turbine state
            simulation.turbinestate.to_gtsim(result)

            % set turbulence block
            simulation.wind.to_gtsim(result)

            if isa(simulation,"cassette.simulation.OffshoreCase")
                simulation.wave.to_gtsim(result)
                simulation.current.to_gtsim(result)
            end

            result.metadata=simulation.to_struct();
            
        end
        % function wtg=get.ofxturbine(obj)
        %     obj=obj.ofxmodel.objects;
        %     obj_type=cellfun(@(obj)obj.type,obj);
        %     wtg=obj(obj_type==ofx.otTurbine);
        %     if length(wtg)>1
        %         error("too many turbines found in model")
        %     else
        %         wtg=wtg{1};
        %     end
        % end
        % function con=get.ofxcontroller(obj)
        %     obj=obj.ofxmodel.objects;
        %     obj_type=cellfun(@(obj)obj.type,obj);
        %     con=obj(obj_type==ofx.otExternalFunction);
        %     if length(con)>1
        %         error("too many external functions found in model. Uncertain which one is the external controller.")
        %     else
        %         con=con{1};
        %     end
        % end
        % function nac=get.ofxnacelle(obj)
        %     nac=obj.ofxmodel(obj.ofxturbine.Connection);
        % end
        % function D=get.rotor_diameter(obj)
        %     wtg=obj.ofxturbine;
        %     D=2*(wtg.HubRadius+max(wtg.BladeSectionCumulativeLength));
        % end
        % function hh=get.hub_height(obj)
        %     if isempty(obj.hub_height)
        % 
        %         %create object method
        %         hub=obj.ofxmodel.CreateObject(ofx.otConstraint,"hub_center");
        %         hub.Connection=obj.ofxturbine.Name;
        %         hub.InFrameInitialX=0;
        %         hub.InFrameInitialY=0;
        %         hub.InFrameInitialZ=0;
        %         hub.Connection="Fixed";
        %         hh=hub.InFrameInitialZ;
        %         obj.ofxmodel.DestroyObject(hub);
        % 
        %         obj.hub_height=hh;
        %     else
        %         hh=obj.hub_height;
        %     end
        % 
        % 
        % end
    end


end