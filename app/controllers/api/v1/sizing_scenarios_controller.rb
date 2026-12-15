class Api::V1::SizingScenariosController < ApplicationController
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  def index
    scenarios = current_user.sizing_scenarios
    render json: scenarios.map { |scenario| scenario_response(scenario) }
  end

  def create
    scenario = current_user.sizing_scenarios.new(sizing_scenario_params)

    if scenario.save
      render json: scenario_response(scenario), status: :created
    else
      render json: { errors: scenario.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def show
    scenario = current_user.sizing_scenarios.find(params[:id])
    render json: scenario_response(scenario)
  end

  def update
    scenario = current_user.sizing_scenarios.find(params[:id])

    if scenario.update(sizing_scenario_params)
      render json: scenario_response(scenario)
    else
      render json: { errors: scenario.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    scenario = current_user.sizing_scenarios.find(params[:id])
    scenario.destroy!

    head :no_content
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

  def request_authentication
    render json: { errors: [ "Authentication required." ] }, status: :unauthorized
  end

  def render_not_found
    render json: { errors: [ "Sizing scenario not found." ] }, status: :not_found
  end

  def scenario_response(scenario)
    response = {
      id: scenario.id,
      name: scenario.name,
      inputs: scenario.attributes.except(
        "id",
        "name",
        "user_id",
        "created_at",
        "updated_at"
      )
    }

    if scenario.valid?
      response[:calculation] = SizingCalculator.new(scenario).call
    else
      response[:errors] = scenario.errors.full_messages
    end

    response
  end
end
