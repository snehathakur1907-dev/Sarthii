const pedestrianRouting = require('../../src/services/pedestrian-routing.service');

const shape = 'cyvzs@aqwvaDbEyTtAoId@uBbEaOLmIByOCgDUmM{SfAsCl@}BBoDo@uF_CaDuByIyF{B}@yBCmC^kExCeArAmBhFc@l@[VkAGqBy@eGmFyBqCoDqC_Au@';

function response() {
  return {
    ok: true,
    json: async () => ({
      trip: {
        summary: { length: 0.2, time: 180 },
        legs: [{
          shape,
          maneuvers: [
            { instruction: 'Walk straight.', length: 0.1, begin_shape_index: 0 },
            { instruction: 'Turn right.', length: 0.1, begin_shape_index: 2 },
          ],
        }],
      },
    }),
  };
}

beforeEach(() => {
  global.fetch = jest.fn(async () => response());
});

afterEach(() => {
  delete global.fetch;
});

test('generates walking geometry and accessible bilingual cards from Valhalla polyline', async () => {
  const route = await pedestrianRouting.generate({
    routeType: 'walking',
    destinationName: 'Demo Work',
    origin: { latitude: 27.717245, longitude: 85.32396 },
    destination: { latitude: 27.719, longitude: 85.326 },
  });
  expect(route.geometry.length).toBeGreaterThan(2);
  expect(route.distanceMetres).toBe(200);
  expect(route.steps).toEqual(expect.arrayContaining([
    expect.objectContaining({ instructionEn: expect.stringContaining('metres') }),
    expect.objectContaining({ instructionNe: expect.stringContaining('मिटर') }),
    expect.objectContaining({ stepType: 'arrive' }),
  ]));
});

test('walking and bus generation only uses explicitly configured bus points', async () => {
  const route = await pedestrianRouting.generate({
    routeType: 'walking_bus',
    destinationName: 'Demo Market',
    origin: { latitude: 27.717245, longitude: 85.32396 },
    boarding: { latitude: 27.7179, longitude: 85.3248 },
    exit: { latitude: 27.7195, longitude: 85.3272 },
    destination: { latitude: 27.7202, longitude: 85.328 },
  });
  expect(global.fetch).toHaveBeenCalledTimes(2);
  expect(route.steps.filter((step) => step.stepType === 'board')).toHaveLength(1);
  expect(route.steps.filter((step) => step.stepType === 'alight')).toHaveLength(1);
  expect(route.steps.find((step) => step.stepType === 'board')).toEqual(
    expect.objectContaining({ latitude: 27.7179, longitude: 85.3248 }),
  );
});
