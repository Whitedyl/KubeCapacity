class SizingScenariosController < ApplicationController
  def new
    @scenario = SizingScenario.new(system_reserved_percentage: 20)
  end

  def create
    @scenario = current_user.sizing_scenarios.new(sizing_scenario_params)

    if @scenario.save
      redirect_to @scenario, notice: "Sizing scenario created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @scenario = current_user.sizing_scenarios.find(params[:id])
  end

  def update
    @scenario = current_user.sizing_scenarios.find(params[:id])

    if @scenario.update(sizing_scenario_params)
      redirect_to @scenario, notice: "Sizing scenario updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    scenario = current_user.sizing_scenarios.find(params[:id])
    scenario.destroy!

    redirect_to sizing_scenarios_path, notice: "Sizing scenario deleted."
  end

  def index
    @scenarios = current_user.sizing_scenarios.order(created_at: :desc)
    @scenario_rows = @scenarios.map do |scenario|
      calculation = SizingCalculator.new(scenario).call if scenario.valid?
      [ scenario, calculation ]
    end
  end

  def show
    @scenario = current_user.sizing_scenarios.find(params[:id])
    @calculation = SizingCalculator.new(@scenario).call if @scenario.valid?
  end

  private

  def sizing_scenario_params
    params.require(:sizing_scenario).permit(
      :name,
      :replica_count,
      :cpu_request_millicores,
      :memory_request_megabytes,
      :node_cpu_millicores,
      :node_memory_megabytes,
      :system_reserved_percentage
    )
  end
end
