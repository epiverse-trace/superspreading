test_that("dpoislnorm works as expected", {
  expect_snapshot(dpoislnorm(x = 1, meanlog = 1, sdlog = 1))
  expect_snapshot(dpoislnorm(x = 1:10, meanlog = 1, sdlog = 1))
})

test_that("ppoislnorm works as expected", {
  expect_snapshot(ppoislnorm(q = 1, meanlog = 1, sdlog = 1))
  expect_snapshot(ppoislnorm(q = 1:10, meanlog = 1, sdlog = 1))
  expect_true(is.nan(ppoislnorm(q = NaN, meanlog = 1, sdlog = 1)))
  expect_true(is.na(ppoislnorm(q = NA, meanlog = 1, sdlog = 1)))
  expect_identical(unname(ppoislnorm(q = "1", meanlog = 1, sdlog = 1)), 0)
})

test_that("dpisweibull works as expected", {
  expect_snapshot(dpoisweibull(x = 1, shape = 1, scale = 1))
  # Poisson-exponential is the geometric distribution
  expect_equal(
    dpoisweibull(x = 1:10, shape = 1, scale = 1),
    stats::dgeom(1:10, prob = 1 / 2)
  )
})

test_that("ppoisweibull works as expected", {
  expect_snapshot(ppoisweibull(q = 1, shape = 1, scale = 1))
  expect_snapshot(ppoisweibull(q = 1:10, shape = 1, scale = 1))
  expect_true(is.nan(ppoisweibull(q = NaN, shape = 1, scale = 1)))
  expect_true(is.na(ppoisweibull(q = NA, shape = 1, scale = 1)))
  expect_identical(unname(ppoisweibull(q = "1", shape = 1, scale = 1)), 0)
})

# sum over a fine grid of log(lambda), independent of stats::integrate()
grid_density <- function(x, dmixing) {
  step <- 1e-3
  u <- seq(-40, 10, by = step)
  vapply(x, function(x) {
    sum(stats::dpois(x, exp(u)) * dmixing(exp(u)) * exp(u)) * step
  }, FUN.VALUE = numeric(1))
}

test_that("dpoislnorm is accurate for superspreading events", {
  x <- c(0, 5, 20, 40, 50, 80, 100, 120, 200)
  expect_equal(
    log(dpoislnorm(x = x, meanlog = -1, sdlog = 1.5)),
    log(
      grid_density(x, function(l) stats::dlnorm(l, meanlog = -1, sdlog = 1.5))
    ),
    tolerance = 1e-6
  )
})

test_that("dpoisweibull is accurate for superspreading events", {
  x <- c(0, 5, 20, 40, 50, 80, 100, 120, 200)
  expect_equal(
    log(dpoisweibull(x = x, shape = 0.5, scale = 1)),
    log(
      grid_density(x, function(l) stats::dweibull(l, shape = 0.5, scale = 1))
    ),
    tolerance = 1e-6
  )
  # Poisson-exponential is the geometric distribution
  expect_equal(
    log(dpoisweibull(x = x, shape = 1, scale = 3)),
    stats::dgeom(x, prob = 1 / 4, log = TRUE),
    tolerance = 1e-6
  )
})

test_that("dpoisweibull approaches the Poisson distribution for large shape", {
  expect_equal(
    dpoisweibull(x = 0:5, shape = 1e5, scale = 2),
    stats::dpois(0:5, lambda = 2),
    tolerance = 1e-4
  )
})

test_that("Poisson compound densities are zero for invalid parameters", {
  expect_identical(dpoislnorm(x = 1, meanlog = 1, sdlog = -1), 0)
  expect_identical(dpoisweibull(x = 1, shape = 1, scale = -1), 0)
})
