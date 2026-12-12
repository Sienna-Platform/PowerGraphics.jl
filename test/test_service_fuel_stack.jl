# Reserve-provision stacks by fuel with the requirement line (`plot_reserve`) on both
# backends, checked against the raw `ActivePowerReserveVariable` and
# `RequirementTimeSeriesParameter` results.

(service_results_uc, service_results_ed) = run_test_sim(TEST_RESULT_DIR, TEST_SIM_NAME)
service_sys = PSI.get_system(service_results_uc)
reg1 = get_component(VariableReserve{ReserveUp}, service_sys, "REG1")

_read_wide(results, key) = only(
    values(
        PSI.read_results_with_keys(
            results,
            [key];
            table_format = IS.TableFormat.WIDE,
        ),
    ),
)

# One column per contributing device.
reg1_raw = _read_wide(
    service_results_uc,
    PSI.VariableKey(ActivePowerReserveVariable, VariableReserve{ReserveUp}, "REG1"),
)
# A single column named after the service.
reg1_requirement = _read_wide(
    service_results_uc,
    PSI.ParameterKey(RequirementTimeSeriesParameter, VariableReserve{ReserveUp}, "REG1"),
)[
    !,
    "REG1",
]

reserve_plot(backend, services; kwargs...) = plot_reserve(
    service_results_uc,
    services;
    backend = backend,
    set_display = false,
    stack = true,
    auto_units = false,
    kwargs...,
)

# The provision bands, without the requirement line.
provision_map(p) = filter(((label, _),) -> label != "Requirement", series_map(p))

@testset "$backend_pkg reserve stack matches the reserve results" for (
    backend_pkg,
    backend,
) in TEST_BACKENDS
    p = reserve_plot(backend, "REG1")
    @test get_plot_title(p) == "REG1"
    @test !("Load" in series_labels(p))
    # The service object, its name, a vector and its type select the same plot,
    # including a service taken from another copy of the system.
    @test series_map(reserve_plot(backend, reg1)) == series_map(p)
    reg1_copy = get_component(VariableReserve{ReserveUp}, deepcopy(service_sys), "REG1")
    @test series_map(reserve_plot(backend, reg1_copy)) == series_map(p)
    @test series_map(reserve_plot(backend, [reg1, "REG1"])) == series_map(p)
    @test series_map(reserve_plot(backend, VariableReserve{ReserveUp})) == series_map(p)

    # Categories partition the product's total provision.
    total = vec(sum(Matrix(PA.no_datetime(reg1_raw)); dims = 2))
    @test sum(values(provision_map(p))) ≈ total

    # The requirement line is the stored parameter, in the provision's units.
    @test series_values(p, "Requirement") ≈ reg1_requirement
    @test series_values(p, "Requirement") ≈ total
    @test !(
        "Requirement" in series_labels(reserve_plot(backend, reg1; requirement = false))
    )

    # Each category holds the devices the energy stack puts in it, in its color.
    p_energy = plot_fuel(
        service_results_uc;
        backend = backend,
        set_display = false,
        stack = true,
        auto_units = false,
    )
    energy_colors = Dict(zip(series_labels(p_energy), series_colors(p_energy)))
    contributing = Set(get_contributing_devices(service_sys, reg1))
    categories = PA.Selectors.injector_categories
    for (label, values) in provision_map(p)
        @test haskey(energy_colors, label)
        members =
            get_name.(
                filter(
                    in(contributing),
                    collect(get_components(categories[label], service_sys)),
                ),
            )
        @test !isempty(members)
        @test values ≈ vec(sum(Matrix(reg1_raw[!, members]); dims = 2))
        @test Dict(zip(series_labels(p), series_colors(p)))[label] == energy_colors[label]
    end

    # A window starting at the first step of the second simulation run.
    steps_per_run = nrow(reg1_raw) ÷ length(PSI.get_timestamps(service_results_uc))
    window = (steps_per_run + 1):(steps_per_run + 4)
    p_win = reserve_plot(
        backend,
        "REG1";
        initial_time = reg1_raw[first(window), "DateTime"],
        horizon = length(window),
    )
    @test sort(series_labels(p_win)) == sort(series_labels(p))
    for (label, values) in series_map(p_win)
        @test values ≈ series_values(p, label)[window]
    end

    @test_throws "No reserve results for service \"REG2\"; reserve products in the results: REG1" reserve_plot(
        backend,
        "REG2",
    )
    @test_throws "reserve products in the results: none" plot_reserve(
        service_results_ed,
        reg1;
        backend = backend,
        set_display = false,
    )
    @test_throws "No reserve results for services of type" reserve_plot(
        backend,
        VariableReserve{ReserveDown},
    )
end

@testset "service lookup matches by type and name" begin
    up = VariableReserve{ReserveUp}(nothing)
    down = VariableReserve{ReserveDown}(nothing)
    same_name = [up, down]
    @test PG._select_service(same_name, down) === down
    @test_throws "Several reserve products are named \"init\"" PG._select_service(
        same_name,
        "init",
    )
end

@testset "missing requirement warns and is skipped" begin
    # The ED problem has the service in its system but no reserve model.
    reg1_ed =
        get_component(
            VariableReserve{ReserveUp},
            PSI.get_system(service_results_ed),
            "REG1",
        )
    @test isnothing(
        @test_logs (:warn, r"No reserve requirement for REG1 ") PG._reserve_requirement(
            service_results_ed,
            [reg1_ed],
        )
    )
end

# A single problem whose system has two upward reserves sharing all thermal
# units (and one downward reserve), to exercise summing across services.
function run_two_reserve_prob()
    sys = PSB.build_system(PSB.PSITestSystems, "c_sys5_uc"; add_reserves = true)
    prob = DecisionModel(
        template_unit_commitment(),
        sys;
        optimizer = optimizer_with_attributes(HiGHS.Optimizer, "mip_rel_gap" => 0.01),
        horizon = Hour(24),
    )
    build!(prob; output_dir = mktempdir())
    solve!(prob)
    return OptimizationProblemResults(prob)
end

two_reserve_results = run_two_reserve_prob()

@testset "$backend_pkg reserve plot sums several services" for (
    backend_pkg,
    backend,
) in TEST_BACKENDS
    up_names = ["Reserve1", "Reserve11"]
    provision = sum(
        vec(
            sum(
                Matrix(
                    PA.no_datetime(
                        _read_wide(
                            two_reserve_results,
                            PSI.VariableKey(
                                ActivePowerReserveVariable,
                                VariableReserve{ReserveUp},
                                name,
                            ),
                        ),
                    ),
                );
                dims = 2,
            ),
        ) for name in up_names
    )
    requirement = sum(
        _read_wide(
            two_reserve_results,
            PSI.ParameterKey(
                RequirementTimeSeriesParameter,
                VariableReserve{ReserveUp},
                name,
            ),
        )[
            !,
            name,
        ] for name in up_names
    )

    p = plot_reserve(
        two_reserve_results,
        up_names;
        backend = backend,
        set_display = false,
        auto_units = false,
    )
    @test get_plot_title(p) == "Reserve1 + Reserve11"
    @test sum(values(provision_map(p))) ≈ provision
    @test series_values(p, "Requirement") ≈ requirement
    # The service type selects the same two products.
    @test series_map(
        plot_reserve(
            two_reserve_results,
            VariableReserve{ReserveUp};
            backend = backend,
            set_display = false,
            auto_units = false,
        ),
    ) == series_map(p)
    @test_throws "must share one concrete type" plot_reserve(
        two_reserve_results,
        ["Reserve1", "Reserve2"];
        backend = backend,
        set_display = false,
    )
    @test_throws "No reserve services given" plot_reserve(
        two_reserve_results,
        String[];
        backend = backend,
        set_display = false,
    )
end

@testset "reserve stack is identical across backends" begin
    plots = Dict(pkg => reserve_plot(backend, reg1) for (pkg, backend) in TEST_BACKENDS)
    cm = plots["cairomakie"]
    pl = plots["plotlylight"]

    @test series_labels(cm) == series_labels(pl)
    @test series_colors(cm) == series_colors(pl)
    for (a, b) in zip(series_ydata(cm), series_ydata(pl))
        @test a ≈ b
    end
end
