class CardMachinesController < ApplicationController
  include StationContext

  load_and_authorize_resource except: :create

  def index
    machines = @card_machines.includes(:station).order("stations.name").ordered.references(:station)
    machines = machines.where(station: current_station) if current_station
    @pagy, @card_machines = pagy(machines)
  end

  def new
    @card_machine.station ||= current_station
  end

  def create
    @card_machine = CardMachine.new(card_machine_params)
    @card_machine.station = current_user.station if current_user.station_role?
    authorize! :create, @card_machine

    if @card_machine.save
      redirect_to card_machines_path, notice: "Card machine added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @card_machine.update(card_machine_params.except(:station_id))
      redirect_to card_machines_path, notice: "Card machine updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def card_machine_params
    params.require(:card_machine).permit(:station_id, :bank_name, :terminal_id, :active)
  end
end
